(** Regression tests for Review #7/#9 flow soundness in [Cabol_cir]:
    paragraph PERFORM returns must carry transitive modified state,
    loop-carried state must survive PERFORMed bodies, reversed
    PERFORM VARYING comparisons must normalize to the correct trip
    count (reversed [bound IS NOT LESS THAN varying] is
    [varying <= bound], a lower-bound test a positive step can never
    satisfy by growing), and positive literal / identifier steps must
    step by their true amount via a finite trip count rather than a
    unit-step range index. Unsupported shapes (nonpositive step,
    equality bound a step may skip, lower-bound direction, step or
    bound assigned in the body directly / via PERFORM / through a
    REDEFINES alias) must refuse or reject, never diverge silently.
    Semantic cases run under pinned [pluc] at both O1 and O3. *)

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

let loop_src_full hdr extra ~from ~by ~until ~body =
  hdr
  ^ "       MAIN.\n\
     \           PERFORM VARYING WS-IDX FROM " ^ from ^ " BY " ^ by ^ "\n\
     \                   UNTIL " ^ until ^ "\n"
  ^ body
  ^ "           END-PERFORM.\n\
     \           ACCEPT.\n"
  ^ extra
  ^ end_contract

let sum_body = "     \              ADD WS-IDX TO WS-SUM\n"

(* Runtime-checking loop: post-loop REJECTs unless WS-SUM and the
   varying exit value both match the COBOL semantics. *)
let loop_check_src_full hdr ~from ~by ~until ~sum ~idx =
  hdr
  ^ "       MAIN.\n\
     \           PERFORM VARYING WS-IDX FROM " ^ from ^ " BY " ^ by ^ "\n\
     \                   UNTIL " ^ until ^ "\n"
  ^ sum_body
  ^ "           END-PERFORM.\n\
     \           IF WS-SUM IS NOT EQUAL TO " ^ sum ^ "\n\
     \              REJECT BECAUSE \"WS-SUM mismatch\"\n\
     \           END-IF.\n\
     \           IF WS-IDX IS NOT EQUAL TO " ^ idx ^ "\n\
     \              REJECT BECAUSE \"WS-IDX exit mismatch\"\n\
     \           END-IF.\n\
     \           ACCEPT.\n"
  ^ end_contract

let loop_src ~from ~by ~until ~body = loop_src_full header "" ~from ~by ~until ~body

let loop_check_src ~from ~by ~until ~sum ~idx =
  loop_check_src_full header ~from ~by ~until ~sum ~idx

let replace_once hay needle replacement =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    if i + n > h then hay
    else if String.sub hay i n = needle then
      String.sub hay 0 i ^ replacement ^ String.sub hay (i + n) (h - i - n)
    else go (i + 1)
  in
  go 0

let header_step0 =
  replace_once header "WS-STEP PIC S9(18) USAGE COMP-5 VALUE 2."
    "WS-STEP PIC S9(18) USAGE COMP-5 VALUE 0."

let header_redefines =
  replace_once header "01 WS-STEP PIC S9(18) USAGE COMP-5 VALUE 2."
    "01 WS-STEP-BASE PIC S9(18) USAGE COMP-5 VALUE 2.\n\
     \       01 WS-STEP REDEFINES WS-STEP-BASE PIC S9(18) USAGE COMP-5."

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

let collect_for_acc_tys (prog : IR.program) : IR.ty list =
  let acc = ref [] in
  let rec go (e : IR.expr) =
    match e with
    | IR.EForRange (s, _) ->
        acc := s.IR.for_acc_ty :: !acc;
        go s.IR.for_lo;
        go s.IR.for_hi;
        go s.IR.for_acc_init;
        Option.iter (go) s.IR.for_stop;
        go s.IR.for_body
    | IR.ELet (_, _, a, b, _) -> go a; go b
    | IR.EIf (a, b, c, _) -> go a; go b; go c
    | IR.EBinop (_, a, b, _) -> go a; go b
    | IR.EHalt (a, _) | IR.EUnop (_, a, _) -> go a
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

(* ---- pinned-pluc runtime harness (O1 + O3) ---- *)

module O = Cabol_common.Optimization_level

(* Spending ScriptContext for the FILLER linkage header (same shape as
   scripts/test_pluc_integration.sh build_ppl_ctx). *)
let pluc_ctx =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, \
   Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], \
   Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], \
   Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], \
   I 0], Constr 0 [B #00], Constr 1 [Constr 0 [B #00, I 0], \
   Constr 0 [Constr 0 []]]]))"

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h && (String.sub hay i n = needle || go (i + 1))
  in
  go 0

let compile_uplc_text name prog level =
  let cfg = Cabol_backend.Backend_config.default () in
  match
    Cabol_backend.Cardano_ir_lower.compile ~requested_optimization:level
      cfg prog
  with
  | Error diags ->
      assert_failure
        (name ^ ": backend compile failed: "
         ^ String.concat "; "
             (List.map (fun (d : Cabol_backend.Diagnostic.t) -> d.code) diags))
  | Ok out -> (
      match out.Cabol_backend.Compile.artifacts with
      | None -> assert_failure (name ^ ": no backend artifacts")
      | Some a -> a.Cabol_backend.Backend_artifacts.uplc_text)

let pluc_run_text name text =
  assert_bool (name ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let uplc_path = Filename.concat tmpdir (name ^ ".uplc") in
  let out_path = uplc_path ^ ".out" in
  let oc = open_out uplc_path in
  output_string oc text;
  close_out oc;
  ignore
    (Sys.command
       (Printf.sprintf "timeout 30 pluc %s --arg %s > %s 2>&1"
          (Filename.quote uplc_path) (Filename.quote pluc_ctx)
          (Filename.quote out_path)));
  let ic = open_in out_path in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_channel buf ic 4096
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let expect_runtime_accept name src =
  let prog = expect_ok name (lower_src name src) in
  List.iter
    (fun (level, lname) ->
      let text = compile_uplc_text (name ^ "-" ^ lname) prog level in
      let output = pluc_run_text (name ^ "-" ^ lname) text in
      assert_bool
        (Printf.sprintf "%s [%s]: expected (con unit ()), output: %s" name
           lname (String.escaped output))
        (contains output "(con unit ())"))
    [ (O.O3, "O3"); (O.O1, "O1") ]

let expect_runtime_reject name src =
  let prog = expect_ok name (lower_src name src) in
  List.iter
    (fun (level, lname) ->
      let text = compile_uplc_text (name ^ "-" ^ lname) prog level in
      let output = pluc_run_text (name ^ "-" ^ lname) text in
      assert_bool
        (Printf.sprintf "%s [%s]: expected pluc rejection, output: %s" name
           lname (String.escaped output))
        (not (contains output "(con unit ())")
         && contains output "error"))
    [ (O.O3, "O3"); (O.O1, "O1") ]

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
  (* 10 < WS-IDX  <=>  WS-IDX > 10: sum 1..10 = 55, exit value 11. *)
  expect_runtime_accept "loop_rev"
    (loop_check_src ~from:"1" ~by:"1" ~until:"10 IS LESS THAN WS-IDX"
       ~sum:"55" ~idx:"11")

let test_loop_reversed_not_greater _ctx =
  (* 10 <= WS-IDX  <=>  WS-IDX >= 10: sum 1..9 = 45, exit value 10. *)
  expect_runtime_accept "loop_rev_ng"
    (loop_check_src ~from:"1" ~by:"1" ~until:"10 IS NOT GREATER THAN WS-IDX"
       ~sum:"45" ~idx:"10")

let test_loop_var_left_control _ctx =
  expect_runtime_accept "loop_control"
    (loop_check_src ~from:"1" ~by:"1" ~until:"WS-IDX IS GREATER THAN 10"
       ~sum:"55" ~idx:"11")

let test_loop_inclusive_direct _ctx =
  (* WS-IDX >= 10: sum 1..9 = 45, exit value 10. *)
  expect_runtime_accept "loop_incl"
    (loop_check_src ~from:"1" ~by:"1" ~until:"WS-IDX IS NOT LESS THAN 10"
       ~sum:"45" ~idx:"10")

let test_loop_variable_step _ctx =
  (* Review probe: BY WS-STEP (=2) from 1 until > 10 visits
     1,3,5,7,9: sum 25, exit value 11. *)
  expect_runtime_accept "loop_step_var"
    (loop_check_src ~from:"1" ~by:"WS-STEP"
       ~until:"WS-IDX IS GREATER THAN 10" ~sum:"25" ~idx:"11")

let test_loop_literal_step _ctx =
  expect_runtime_accept "loop_step_2"
    (loop_check_src ~from:"1" ~by:"2" ~until:"WS-IDX IS GREATER THAN 10"
       ~sum:"25" ~idx:"11")

let test_loop_step_inclusive _ctx =
  (* BY 3 from 1 until >= 10 visits 1,4,7: sum 12, exit value 10. *)
  expect_runtime_accept "loop_step_incl"
    (loop_check_src ~from:"1" ~by:"3" ~until:"WS-IDX IS NOT LESS THAN 10"
       ~sum:"12" ~idx:"10")

let test_loop_reachable_equality _ctx =
  expect_runtime_accept "loop_eq_reachable"
    (loop_check_src ~from:"1" ~by:"2" ~until:"WS-IDX IS EQUAL TO 7"
       ~sum:"9" ~idx:"7")

let test_loop_counter_write _ctx =
  (* Visit 1 and 3. Each body increments the counter before BY 1. *)
  let src = loop_check_src ~from:"1" ~by:"1" ~until:"WS-IDX IS GREATER THAN 4"
      ~sum:"4" ~idx:"5" in
  expect_runtime_accept "loop_counter_write"
    (replace_once src sum_body (sum_body ^ "              ADD 1 TO WS-IDX\n"))

let test_loop_zero_trip _ctx =
  (* FROM already satisfies UNTIL: zero trips, sum 0, exit = FROM. *)
  expect_runtime_accept "loop_zero"
    (loop_check_src ~from:"5" ~by:"1" ~until:"WS-IDX IS GREATER THAN 3"
       ~sum:"0" ~idx:"5")

let test_loop_reversed_not_less_refused _ctx =
  (* [10 IS NOT LESS THAN WS-IDX] is [10 >= WS-IDX], i.e.
     [WS-IDX <= 10]: a lower-bound test a positive step never reaches
     by growing. Must refuse, never lower with inverted semantics. *)
  expect_fallback "loop_rev_nlt"
    (lower_src "loop_rev_nlt"
       (loop_src ~from:"1" ~by:"1" ~until:"10 IS NOT LESS THAN WS-IDX"
          ~body:sum_body))

let test_loop_lower_bound_refused _ctx =
  expect_fallback "loop_lower"
    (lower_src "loop_lower"
       (loop_src ~from:"1" ~by:"1" ~until:"WS-IDX IS LESS THAN 10"
          ~body:sum_body))

let test_loop_equality_refused _ctx =
  (* BY 2 from 1 never equals 10: accepting would diverge/skip. *)
  expect_fallback "loop_eq"
    (lower_src "loop_eq"
       (loop_src ~from:"1" ~by:"2" ~until:"WS-IDX IS EQUAL TO 10"
          ~body:sum_body))

let test_loop_nonpositive_literal_refused _ctx =
  expect_fallback "loop_step_0"
    (lower_src "loop_step_0"
       (loop_src ~from:"1" ~by:"0" ~until:"WS-IDX IS GREATER THAN 10"
          ~body:sum_body))

let test_loop_nonpositive_identifier_rejected _ctx =
  (* WS-STEP = 0 at runtime: lowers with a guard, pluc must reject. *)
  expect_runtime_reject "loop_step_var0"
    (loop_check_src_full header_step0 ~from:"1" ~by:"WS-STEP"
       ~until:"WS-IDX IS GREATER THAN 10" ~sum:"25" ~idx:"11")

let inc_step_para =
  "       INC-STEP.\n\
   \           ADD 1 TO WS-STEP.\n"

let set_idx_para =
  "       SET-IDX.\n\
   \           MOVE 99 TO WS-IDX.\n"

let test_loop_step_written_via_perform_refused _ctx =
  expect_fallback "loop_step_perform"
    (lower_src "loop_step_perform"
       (loop_src_full header inc_step_para ~from:"1" ~by:"WS-STEP"
          ~until:"WS-IDX IS GREATER THAN 10"
          ~body:"     \              PERFORM INC-STEP\n"))

let test_loop_bound_written_via_perform_refused _ctx =
  expect_fallback "loop_bound_perform"
    (lower_src "loop_bound_perform"
       (loop_src_full header inc_step_para ~from:"1" ~by:"1"
          ~until:"WS-IDX IS GREATER THAN WS-STEP"
          ~body:"     \              PERFORM INC-STEP\n"))

let test_loop_varying_written_via_perform_refused _ctx =
  expect_fallback "loop_varying_perform"
    (lower_src "loop_varying_perform"
       (loop_src_full header set_idx_para ~from:"1" ~by:"1"
          ~until:"WS-IDX IS GREATER THAN 10"
          ~body:"     \              PERFORM SET-IDX\n"))

let test_loop_step_written_via_redefines_refused _ctx =
  expect_fallback "loop_step_redefines"
    (lower_src "loop_step_redefines"
       (loop_src_full header_redefines "" ~from:"1" ~by:"WS-STEP"
          ~until:"WS-IDX IS GREATER THAN 10"
          ~body:"     \              MOVE 3 TO WS-STEP-BASE\n"))

let suite =
  "CIR flow soundness"
  >::: [
         "PERFORM return carries writes read by later paragraph"
         >:: test_perform_return_carries_writes;
         "loop-carried state through PERFORMed body" >:: test_loop_carry_through_perform;
         "reversed UNTIL 10 < idx (pluc O1/O3)" >:: test_loop_reversed_less_than;
         "reversed UNTIL 10 <= idx (pluc O1/O3)"
         >:: test_loop_reversed_not_greater;
         "UNTIL idx > 10 control (pluc O1/O3)" >:: test_loop_var_left_control;
         "inclusive UNTIL idx >= 10 (pluc O1/O3)" >:: test_loop_inclusive_direct;
         "variable BY WS-STEP=2 (pluc O1/O3)" >:: test_loop_variable_step;
         "literal BY 2 (pluc O1/O3)" >:: test_loop_literal_step;
         "BY 3 inclusive bound (pluc O1/O3)" >:: test_loop_step_inclusive;
         "reachable equality (pluc O1/O3)" >:: test_loop_reachable_equality;
         "body and step both update counter (pluc O1/O3)" >:: test_loop_counter_write;
         "zero-trip exit value (pluc O1/O3)" >:: test_loop_zero_trip;
         "reversed bound IS NOT LESS THAN varying refused"
         >:: test_loop_reversed_not_less_refused;
         "lower-bound UNTIL direction refused" >:: test_loop_lower_bound_refused;
         "equality UNTIL refused (unreachable)" >:: test_loop_equality_refused;
         "literal BY 0 refused" >:: test_loop_nonpositive_literal_refused;
         "identifier BY 0 rejected at runtime (pluc O1/O3)"
         >:: test_loop_nonpositive_identifier_rejected;
         "step written via PERFORM refused"
         >:: test_loop_step_written_via_perform_refused;
         "bound written via PERFORM refused"
         >:: test_loop_bound_written_via_perform_refused;
         "varying written via PERFORM refused"
         >:: test_loop_varying_written_via_perform_refused;
         "step written via REDEFINES base refused"
         >:: test_loop_step_written_via_redefines_refused;
       ]

let () = run_test_tt_main suite

module Plan = Fc03_fixture_plan
module Backend = Cabol_backend
module Cps = Cabol_cps.Cps_ast
module Cps_builder = Cabol_backend.Cps_builder

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

type error = Plan.error

type compiled = {
  plan : Plan.candidate;
  program : Cps.program;
  input : Backend.Backend_input.t;
  outcome : Backend.Compile.compile_outcome;
  evaluation : Backend.Eval_reference.t;
}

let language_id = "cardalog"
let language_version = "0.0.0"

let format_error = Plan.format_error
let string_of_error = format_error

let error span code message = Error { Plan.code; span; message }

let span_for filename = Cps_builder.synthetic_span ~filename ()

let source_span filename =
  { Syntax.start_pos = { filename; line = 1; column = 1 };
    end_pos = { filename; line = 1; column = 1 } }

let lambda parameter body =
  Cps.TApp (Cps.TValue (Cps.VBuiltin "lambda"), [ Cps.TVar parameter; body ])

let rec build_data_list sp values k index =
  match values with
  | [] -> Cps_builder.prim sp Cps.PMkNilData [ Cps_builder.unit sp ] k
  | raw :: rest ->
      let k_tail = Printf.sprintf "fc03_list_tail_%d" index in
      let k_bytes = Printf.sprintf "fc03_list_bytes_%d" index in
      let k_cell = Printf.sprintf "fc03_list_cell_%d" index in
      Cps_builder.letcont sp k_tail [ "fc03_tail" ]
        (Cps_builder.letcont sp k_bytes [ "fc03_bytes_data" ]
           (Cps_builder.letcont sp k_cell [ "fc03_cell" ]
              (Cps_builder.cont_app sp k [ Cps_builder.var sp "fc03_cell" ])
              (Cps_builder.prim sp Cps.PMkCons
                 [ Cps_builder.var sp "fc03_bytes_data";
                   Cps_builder.var sp "fc03_tail" ]
                 k_cell))
           (Cps_builder.prim sp Cps.PBData
              [ Cps_builder.var sp "fc03_raw_bytes" ] k_bytes))
        (build_data_list sp rest k_tail (index + 1))
      |> fun body ->
      Cps_builder.let_ sp "fc03_raw_bytes"
        (Cps_builder.value sp
           (Cps.VByteString (Bytes.of_string raw))) body

(* [contains] is a runtime List Data walk.  It returns a Bool through the
   supplied continuation and compares the needle with every raw occurrence. *)
let contains_fix sp =
  let walk =
    Cps_builder.letcont sp "fc03_contains_nil" [ "fc03_is_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "fc03_is_nil")
         (Cps_builder.app sp (Cps_builder.var sp "fc03_k")
            [ Cps_builder.bool sp false ])
         (Cps_builder.letcont sp "fc03_contains_head" [ "fc03_head" ]
            (Cps_builder.letcont sp "fc03_contains_bytes" [ "fc03_item" ]
               (Cps_builder.letcont sp "fc03_contains_equal" [ "fc03_equal" ]
                  (Cps_builder.if_ sp (Cps_builder.var sp "fc03_equal")
                     (Cps_builder.app sp (Cps_builder.var sp "fc03_k")
                        [ Cps_builder.bool sp true ])
                     (Cps_builder.letcont sp "fc03_contains_tail" [ "fc03_tail" ]
                        (Cps_builder.app sp (Cps_builder.var sp "fc03_self")
                           [ Cps_builder.var sp "fc03_needle";
                             Cps_builder.var sp "fc03_tail";
                             Cps_builder.var sp "fc03_k" ])
                        (Cps_builder.prim sp Cps.PTailList
                           [ Cps_builder.var sp "fc03_xs" ]
                           "fc03_contains_tail")))
                  (Cps_builder.prim sp Cps.PEqualsByteString
                     [ Cps_builder.var sp "fc03_needle";
                       Cps_builder.var sp "fc03_item" ]
                     "fc03_contains_equal"))
               (Cps_builder.prim sp Cps.PUnBData
                  [ Cps_builder.var sp "fc03_head" ] "fc03_contains_bytes"))
            (Cps_builder.prim sp Cps.PHeadList
               [ Cps_builder.var sp "fc03_xs" ] "fc03_contains_head")))
      (Cps_builder.prim sp Cps.PNullList
         [ Cps_builder.var sp "fc03_xs" ] "fc03_contains_nil")
  in
  Cps.TApp (Cps.TValue (Cps.VBuiltin "fix"),
    [ lambda "fc03_self"
        (lambda "fc03_needle"
           (lambda "fc03_xs" (lambda "fc03_k" walk))) ])

let build_runtime_residual ~sp ~threshold ~required ~actual =
  let contains = contains_fix sp in
  let threshold_check =
    Cps_builder.letcont sp "fc03_threshold_ok" [ "fc03_threshold_passed" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "fc03_threshold_passed")
         (Cps_builder.halt sp (Cps_builder.unit sp))
         (Cps_builder.error sp "FC03 threshold not met"))
      (Cps_builder.prim sp Cps.PLte
         [ Cps_builder.int sp threshold;
           Cps_builder.var sp "fc03_count" ] "fc03_threshold_ok")
  in
  let recurse_same =
    Cps_builder.app sp (Cps_builder.var sp "fc03_self")
      [ Cps_builder.var sp "fc03_rest";
        Cps_builder.var sp "fc03_seen_list";
        Cps_builder.var sp "fc03_count" ]
  in
  let recurse_new =
    Cps_builder.app sp (Cps_builder.var sp "fc03_self")
      [ Cps_builder.var sp "fc03_rest";
        Cps_builder.var sp "fc03_new_seen_list";
        Cps_builder.var sp "fc03_count" ]
  in
  let after_actual =
    Cps_builder.letcont sp "fc03_incremented" [ "fc03_count2" ]
      (Cps_builder.app sp (Cps_builder.var sp "fc03_self")
         [ Cps_builder.var sp "fc03_rest";
           Cps_builder.var sp "fc03_new_seen_list";
           Cps_builder.var sp "fc03_count2" ])
      (Cps_builder.prim sp Cps.PAdd
         [ Cps_builder.var sp "fc03_count"; Cps_builder.int sp 1 ]
         "fc03_incremented")
  in
  let after_present =
    Cps_builder.letcont sp "fc03_present" [ "fc03_is_present" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "fc03_is_present")
         after_actual recurse_new)
      (Cps_builder.app sp (Cps_builder.var sp "fc03_contains")
         [ Cps_builder.var sp "fc03_current";
           Cps_builder.var sp "fc03_actual_list";
           lambda "fc03_present_result"
             (Cps_builder.cont_app sp "fc03_present"
                [ Cps_builder.var sp "fc03_present_result" ]) ])
  in
  let add_to_seen =
    Cps_builder.letcont sp "fc03_new_seen" [ "fc03_new_seen_list" ]
      after_present
      (Cps_builder.prim sp Cps.PMkCons
         [ Cps_builder.var sp "fc03_new_seen_data";
           Cps_builder.var sp "fc03_seen_list" ] "fc03_new_seen")
  in
  let make_seen =
    Cps_builder.letcont sp "fc03_current_data" [ "fc03_new_seen_data" ]
      add_to_seen
      (Cps_builder.prim sp Cps.PBData
         [ Cps_builder.var sp "fc03_current" ] "fc03_current_data")
  in
  let after_seen =
    Cps_builder.letcont sp "fc03_seen" [ "fc03_duplicate" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "fc03_duplicate")
         recurse_same make_seen)
      (Cps_builder.app sp (Cps_builder.var sp "fc03_contains")
         [ Cps_builder.var sp "fc03_current";
           Cps_builder.var sp "fc03_seen_list";
           lambda "fc03_seen_result"
             (Cps_builder.cont_app sp "fc03_seen"
                [ Cps_builder.var sp "fc03_seen_result" ]) ])
  in
  let after_tail =
    Cps_builder.letcont sp "fc03_req_tail" [ "fc03_rest" ]
      after_seen
      (Cps_builder.prim sp Cps.PTailList
         [ Cps_builder.var sp "fc03_required" ] "fc03_req_tail")
  in
  let after_head =
    Cps_builder.letcont sp "fc03_req_bytes" [ "fc03_current" ]
      after_tail
      (Cps_builder.prim sp Cps.PUnBData
         [ Cps_builder.var sp "fc03_req_data" ] "fc03_req_bytes")
  in
  let outer_walk =
    let head_walk =
      Cps_builder.letcont sp "fc03_req_head" [ "fc03_req_data" ]
        after_head
        (Cps_builder.prim sp Cps.PHeadList
           [ Cps_builder.var sp "fc03_required" ] "fc03_req_head")
    in
    let nil_test =
      Cps_builder.letcont sp "fc03_req_is_nil" [ "fc03_is_nil" ]
        (Cps_builder.if_ sp (Cps_builder.var sp "fc03_is_nil")
           threshold_check head_walk)
        (Cps_builder.prim sp Cps.PNullList
           [ Cps_builder.var sp "fc03_required" ] "fc03_req_is_nil")
    in
    nil_test
  in
  let outer_fix =
    Cps.TApp (Cps.TValue (Cps.VBuiltin "fix"),
      [ lambda "fc03_self"
          (lambda "fc03_required"
             (lambda "fc03_seen_list"
                (lambda "fc03_count" outer_walk))) ])
  in
  let required_bytes =
    List.map
      Cabol_kernel.Types.Pub_key_hash.to_string required
  in
  let actual_bytes =
    List.map Cabol_kernel.Types.Pub_key_hash.to_string actual
  in
  Cps_builder.letcont sp "fc03_required_ready" [ "fc03_required_list" ]
    (Cps_builder.letcont sp "fc03_actual_ready" [ "fc03_actual_list" ]
       (Cps_builder.letcont sp "fc03_seen_ready" [ "fc03_empty_seen" ]
          (Cps_builder.let_ sp "fc03_contains" contains
             (Cps_builder.let_ sp "fc03_loop" outer_fix
                (Cps_builder.app sp (Cps_builder.var sp "fc03_loop")
                   [ Cps_builder.var sp "fc03_required_list";
                     Cps_builder.var sp "fc03_empty_seen";
                     Cps_builder.int sp 0 ])))
          (Cps_builder.prim sp Cps.PMkNilData [ Cps_builder.unit sp ]
             "fc03_seen_ready"))
       (build_data_list sp actual_bytes "fc03_actual_ready" 0))
    (build_data_list sp required_bytes "fc03_required_ready" 0)

let int_threshold span threshold =
  let max_int_z = Z.of_string (string_of_int max_int) in
  if Z.compare threshold Z.zero < 0 || Z.compare threshold max_int_z > 0 then
    error span "CLOG-E2718" "threshold is outside the CPS integer literal bound"
  else Ok (int_of_string (Z.to_string threshold))

let build_program ~fixture candidate =
  let* () = Plan.validate ~fixture candidate in
  let filename = candidate.filename in
  let span = span_for filename in
  let* threshold = int_threshold (source_span filename) fixture.threshold in
  let body =
    build_runtime_residual ~sp:span ~threshold
      ~required:fixture.required ~actual:fixture.actual
  in
  let program = Cps_builder.program ~name:"CardaLog-FC03-fixture-residual"
      ~params:[ "ctx" ] ~body ()
  in
  let rendered = Cabol_cps.Cps_pp.program_to_string program in
  if Z.compare (Z.of_int (String.length rendered))
       fixture.limits.max_code_size > 0 then
    error (source_span filename) "CLOG-E2719"
      "generated FC03 CPS exceeds the configured code-size bound"
  else Ok program

let make_input program : Backend.Backend_input.t =
  { program;
    source_files = [];
    field_strategy = Backend.Backend_input.No_fields;
    language_id;
    language_version;
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = None }

let config () =
  let base = Backend.Backend_config.default () in
  { base with
    language_id;
    language_version;
    compiler_version = "cardalog-fc03";
    deterministic_seed = "cardalog-fc03-fixture-residual";
    emit_source_map = false;
    residual_mode = Some Backend.Backend_artifacts.Fixture_residual }

let backend_error filename outcome =
  let span = source_span filename in
  match List.find_opt
      (fun (diagnostic : Backend.Diagnostic.t) ->
        diagnostic.severity = Backend.Diagnostic.Error)
      outcome.Backend.Compile.diagnostics
  with
  | Some diagnostic ->
      error span "CLOG-E2720"
        (Printf.sprintf "backend rejected FC03 residual: %s" diagnostic.message)
  | None -> error span "CLOG-E2721" "backend produced no FC03 residual artifact"

let compile_with ?requested_optimization ~fixture candidate =
  let* program = build_program ~fixture candidate in
  let input = make_input program in
  let outcome = Backend.Compile.compile_from_cps ?requested_optimization (config ()) input in
  match outcome.Backend.Compile.artifacts with
  | None -> backend_error candidate.filename outcome
  | Some artifacts ->
      let evaluation = Backend.Eval_reference.evaluate_validator artifacts in
      let agrees =
        if candidate.reference_accepted then
          Backend.Eval_reference.is_unit_success evaluation
        else Backend.Eval_reference.is_failure evaluation
      in
      if agrees then Ok { plan = candidate; program; input; outcome; evaluation }
      else
        error (source_span candidate.filename) "CLOG-E2722"
          (Printf.sprintf
             "FC03 Reference outcome accepted=%b disagrees with residual evaluation %s"
             candidate.reference_accepted
             (Backend.Eval_reference.string_of_outcome evaluation))

let compile ~fixture __p1 =
  compile_with ~fixture __p1

let compile_fixture_with ?requested_optimization ?(filename = "fc03_fixture.clog") fixture =
  let* candidate = Plan.build ~filename fixture in
  compile_with ?requested_optimization ~fixture candidate

let compile_fixture ?filename __p1 =
  compile_fixture_with ?filename __p1

let lower = build_program
let compile_plan_with ?requested_optimization = compile_with ?requested_optimization

let compile_plan = compile_plan_with ?requested_optimization:None

let evaluate_with ?requested_optimization ~fixture candidate =
  let* compiled = compile_with ?requested_optimization ~fixture candidate in
  Ok compiled.evaluation
let evaluate ~fixture __p1 =
  evaluate_with ~fixture __p1


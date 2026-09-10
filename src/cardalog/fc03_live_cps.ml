(* C7 — the native backend fragment is the only live lowering implementation. *)

module Plan = Fc03_live_plan
module Backend = Cabol_backend
module Cps = Cabol_cps.Cps_ast
module Cps_builder = Backend.Cps_builder
module Fragment = Backend.Residual_sc_fragment
module Enrolled = Cabol_backend.Enrolled_sc_fragment

type error = Plan.error

type artifact_metrics = {
  pretty_bytes : int;
  compact_bytes : int;
  source_map_bytes : int;
  build_fingerprint : string;
}

type artifact_view = {
  uplc_text : string;
  compact_uplc : string;
  source_map : string;
  build_fingerprint : string;
}

type serialization = { flat_bytes : int option; double_cbor_bytes : int option }

type metadata = {
  program_name : string;
  program_params : string list;
  source_files : (string * string option) list;
  language_id : string;
  language_version : string;
  purpose : Cabol_kernel.Script_context.purpose option;
  no_fields : bool;
  residual_mode : Backend.Backend_artifacts.residual_mode option;
}

type compiled = {
  plan : Plan.candidate;
  outcome : Backend.Compile.compile_outcome;
  metrics : artifact_metrics;
  artifacts : artifact_view;
  metadata : metadata;
  program_text : string;
  source_map_locs : Backend.Backend_input.source_map_locs;
}

let language_id = "cardalog"
let language_version = "0.0.0"
let c7_scope = "cardalog-c7-fc03-live"
let c7_seed = "cardalog-c7-fc03-live-v1"
let output_file = "fc03_live.uplc"

let plan compiled = compiled.plan
let metrics compiled = compiled.metrics
let artifacts compiled = compiled.artifacts
let serialization compiled =
  let flat =
    if not (Relcore.pluc_on_path ()) then None
    else
      let input_path = Filename.temp_file "cardalog_c7_" ".uplc" in
      let output_path = Filename.temp_file "cardalog_c7_" ".flat" in
      let cleanup () =
        (try Sys.remove input_path with Sys_error _ -> ());
        (try Sys.remove output_path with Sys_error _ -> ())
      in
      try
        let channel = open_out input_path in
        output_string channel compiled.artifacts.uplc_text;
        close_out channel;
        let command =
          Printf.sprintf "timeout 30 pluc --echo --output-format flat %s > %s 2>/dev/null"
            (Filename.quote input_path) (Filename.quote output_path)
        in
        let result =
          if Sys.command command = 0 then
            try
              let input = open_in_bin output_path in
              let length = in_channel_length input in
              let bytes = really_input_string input length in
              close_in_noerr input;
              if length = 0 then None else Some (Bytes.of_string bytes)
            with Sys_error _ -> None
          else None
        in
        cleanup (); result
      with Sys_error _ -> cleanup (); None
  in
  let double_cbor_bytes =
    match flat with
    | None -> None
    | Some bytes ->
        Some (String.length (Cabol_common.Cip57.double_cbor_wrap_hex bytes) / 2)
  in
  { flat_bytes = Option.map Bytes.length flat; double_cbor_bytes }

let metadata compiled = compiled.metadata
let program_text compiled = compiled.program_text
let source_map_locs compiled = Some compiled.source_map_locs

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let format_error = Plan.format_error
let string_of_error = format_error

let error span code message = Error { Plan.code; span; message }

let source_loc (span : Syntax.span) : Cabol_common.Ast.loc =
  let column value = max 0 (value - 1) in
  { filename = span.start_pos.filename; line_start = span.start_pos.line;
    line_end = span.end_pos.line; col_start = column span.start_pos.column;
    col_end = column span.end_pos.column }

let site stable_name span =
  { Fragment.stable_name; loc = source_loc span }

let int_of_z span label value =
  let max_int_z = Z.of_int max_int in
  if Z.sign value < 0 then
    error span "CLOG-E2779"
      (Printf.sprintf "%s must be non-negative, found %s" label (Z.to_string value))
  else if Z.compare value max_int_z > 0 then
    error span "CLOG-E2779"
      (Printf.sprintf "%s does not fit an OCaml int: %s" label (Z.to_string value))
  else Ok (Z.to_int value)

let fragment_failure span label (fragment_error : Fragment.error) =
  error span "CLOG-E2779"
    (Printf.sprintf "%s: %s: %s" label
       (Fragment.error_code fragment_error) (Fragment.error_message fragment_error))

type lowered = {
  program : Cps.program;
  source_map_locs : Backend.Backend_input.source_map_locs;
}

let build_lowered (plan : Plan.candidate) =
  let* threshold = int_of_z plan.spans.threshold_comparison "FC03 threshold" plan.threshold in
  let* scope =
    match Fragment.make_scope c7_scope with
    | Ok scope -> Ok scope
    | Error e -> fragment_failure plan.spans.finish "C7 scope" e
  in
  let* finish =
    match Fragment.unit_success ~scope ~site:(site "c7_finish" plan.spans.finish) with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure plan.spans.finish "C7 finish" e
  in
  let* residual =
    (* Enrolled RB-01 walk bound (S=8). Canonical [plan.max_signatories]
       fits an int and is ≤ that ceiling, so Enrolled.bounds is the
       plan bound. Flagship --flagship fc03 must not omit [?max_signatories]. *)
    match
      Enrolled.bounded_authorized_signer_count_at_least ~bounds:Enrolled.bounds
        ~scope ~context_var:"ctx" ~authorized:plan.authorized_bytes ~threshold
        ~loop_site:(site "c7_loop" plan.spans.present_rule)
        ~membership_site:(site "c7_membership" plan.spans.authorized_goal)
        ~sum_site:(site "c7_sum" plan.spans.threshold_count)
        ~threshold_site:(site "c7_threshold" plan.spans.threshold_comparison)
        ~overflow_site:(site "c7_overflow" plan.spans.overflow)
        ~reject:"FC03 threshold not met"
        ~overflow_reject:"FC03 signatory bound exceeded" ~success:finish
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure plan.spans.present_rule "C7 authorized signer residual" e
  in
  let program =
    Cps_builder.program ~name:"CardaLog-C7-FC03-live" ~params:[ "ctx" ]
      ~body:(Fragment.term residual) ()
    |> Cardalog_public_private.map_variable_origin ~name:"ctx"
         ~origin:(fun _ -> Some (source_loc plan.spans.signatory_goal))
  in
  let* source_map_locs =
    match Fragment.to_source_map_locs ~output_file residual with
    | Ok locs -> Ok locs
    | Error e -> fragment_failure plan.spans.finish "C7 source map" e
  in
  Ok { program; source_map_locs }

let build_program candidate =
  let* plan = Plan.validate_and_rebuild candidate in
  let* lowered = build_lowered plan in
  Ok lowered.program

let lower = build_program

let make_input (plan : Plan.candidate) source_map_locs program =
  { Backend.Backend_input.program;
    source_files = [ { path = plan.filename; content = Some plan.source } ];
    field_strategy = Backend.Backend_input.No_fields; language_id; language_version;
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = Some (Cardalog_public_private.node_source_map_locs source_map_locs) }

let config () =
  let base = Backend.Backend_config.default () in
  { base with language_id; language_version; compiler_version = "cardalog-c7";
    deterministic_seed = c7_seed; emit_source_map = true; pretty = true;
    validate_semantics = false; residual_mode = Some Backend.Backend_artifacts.Residual }

let backend_error plan outcome message =
  let diagnostic =
    List.find_opt
      (fun (item : Backend.Diagnostic.t) -> item.severity = Backend.Diagnostic.Error)
      outcome.Backend.Compile.diagnostics
  in
  let detail = match diagnostic with Some item -> item.message | None -> message in
  error plan.Plan.spans.finish "CLOG-E2779"
    ("C7 backend rejected the live residual: " ^ detail)

let compile candidate =
  let* plan = Plan.validate_and_rebuild candidate in
  let* lowered = build_lowered plan in
  let input = make_input plan lowered.source_map_locs lowered.program in
  let outcome = Backend.Compile.compile_from_cps (config ()) input in
  match outcome.Backend.Compile.artifacts with
  | None -> backend_error plan outcome "compile produced no C7 artifact"
  | Some artifacts ->
      (match artifacts.uplc_compact_text, artifacts.source_map_v3 with
       | Some compact, Some source_map ->
           let metrics =
             { pretty_bytes = String.length artifacts.uplc_text;
               compact_bytes = String.length compact;
               source_map_bytes = String.length source_map;
               build_fingerprint = artifacts.build_fingerprint }
           in
           let artifact_view =
             { uplc_text = artifacts.uplc_text; compact_uplc = compact;
               source_map; build_fingerprint = artifacts.build_fingerprint }
           in
           let metadata =
             { program_name = lowered.program.name; program_params = lowered.program.params;
               source_files = List.map
                 (fun (source : Backend.Backend_input.source_file) ->
                   source.path, source.content) input.source_files;
               language_id = input.language_id; language_version = input.language_version;
               purpose = input.purpose;
               no_fields = (match input.field_strategy with
                 | Backend.Backend_input.No_fields -> true
                 | Backend.Backend_input.Cabol_fields _ -> false);
               residual_mode = Some Backend.Backend_artifacts.Residual }
           in
           Ok { plan; outcome; metrics; artifacts = artifact_view; metadata;
                program_text = Cabol_cps.Cps_pp.program_to_string lowered.program;
                source_map_locs = lowered.source_map_locs }
       | None, _ -> backend_error plan outcome "compile produced no compact UPLC"
       | _, None -> backend_error plan outcome "compile produced no source map")

let compile_plan = compile

let evaluate compiled data =
  match compiled.outcome.Backend.Compile.artifacts with
  | Some artifacts -> Backend.Eval_reference.evaluate_validator_with_data artifacts data
  | None -> Backend.Eval_reference.Unsupported "C7 compiled result has no artifact"

let pluc_cost ?apply compiled =
  Relcore.pluc_cost_of_outcome ?apply compiled.outcome

(* C4i — live ScriptContext lowering.  All context decoding is delegated to
   the finalized shared Residual_sc_fragment substrate. *)

module Plan = Fc01_live_plan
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

type metadata = {
  program_name : string;
  program_params : string list;
  source_files : (string * string option) list;
  language_id : string;
  language_version : string;
  purpose : Cabol_kernel.Script_context.purpose option;
  no_fields : bool;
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

let plan compiled = compiled.plan
let metrics compiled = compiled.metrics
let artifacts compiled = compiled.artifacts
let metadata compiled = compiled.metadata
let program_text compiled = compiled.program_text
let source_map_locs compiled = Some compiled.source_map_locs
let residual_mode compiled =
  Option.bind compiled.outcome.Backend.Compile.artifacts
    (fun artifacts -> artifacts.Backend.Backend_artifacts.residual_mode)

let language_id = "cardalog"
let language_version = "0.0.0"
let c4i_scope = "cardalog-c4i-fc01-live"
let c4i_seed = "cardalog-c4i-fc01-live-v1"
let output_file = "fc01_live.uplc"

let ( let* ) = Fc_live_common.result_bind

let format_error = Plan.format_error
let string_of_error = format_error

(* L51 note: this one-line constructor stays local — it builds the Plan's
   nominal [error] record behind the plan's translucent interface (the
   shared Fc_live_common.error_scs cannot, across the .mli boundary). *)
let error span code message = Error { Plan.code; span; message }

(* Syntax positions are one-based.  Source Map v3 source columns are
   zero-based, so the conversion is explicit at this frontend boundary. *)
(* L51: shared skeleton *)
let site stable_name span : Fragment.site = Fc_live_common.site stable_name span

let int_of_z span label value =
  let max_int_z = Z.of_int max_int in
  if Z.sign value < 0 then
    error span "CLOG-E2738"
      (Printf.sprintf "%s must be non-negative, found %s" label (Z.to_string value))
  else if Z.compare value max_int_z > 0 then
    error span "CLOG-E2738"
      (Printf.sprintf "%s does not fit an OCaml int: %s" label (Z.to_string value))
  else Ok (Z.to_int value)

let fragment_failure span label fragment_error =
  error span "CLOG-E2738"
    (Printf.sprintf "%s: %s: %s" label
       (Fragment.error_code fragment_error)
       (Fragment.error_message fragment_error))

type lowered = {
  fragment : Fragment.fragment;
  program : Cps.program;
  source_map_locs : Backend.Backend_input.source_map_locs;
}

let build_lowered (plan : Plan.candidate) =
  let* minimum = int_of_z plan.spans.payout_threshold "FC01 minimum" plan.minimum in
  let* deadline = int_of_z plan.spans.validity "FC01 deadline" plan.deadline in
  let* scope =
    match Fragment.make_scope c4i_scope with
    | Ok scope -> Ok scope
    | Error fragment_error -> fragment_failure plan.spans.finish "C4i scope" fragment_error
  in
  let* finish =
    match Fragment.unit_success ~scope ~site:(site "c4i_finish" plan.spans.finish) with
    | Ok fragment -> Ok fragment
    | Error fragment_error -> fragment_failure plan.spans.finish "C4i finish" fragment_error
  in
  let* paid =
    match
      Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope ~context_var:"ctx"
        ~decoder_use_site:(site "c4i_paid_loop" plan.spans.paid_loop)
        ~stable_projection_site:None ~reject:"FC01 paid below minimum"
        ~body:(fun context ->
          let* validity =
            Fragment.validity_starts_at_or_after_in_context ~context ~deadline
              ~site:(site "c4i_validity" plan.spans.validity)
              ~reject:"FC01 validity too early" ~success:finish
          in
          (* The output walk reads the whole list. [plan.max_outputs]
             stays the planner's finite bound and is not a walk cap.
             Limit removal, 2026-10-14. *)
          Enrolled.bounded_value_paid_to_at_least_in_context
            ~bounds:Enrolled.bounds ~context
            ~beneficiary_credential:(Bytes.of_string plan.beneficiary)
            ~minimum
            ~loop_site:(site "c4i_paid_loop" plan.spans.paid_loop)
            ~projection_site:(site "c4i_output_projection" plan.spans.projection)
            ~filter_site:(site "c4i_beneficiary_filter" plan.spans.filter)
            ~sum_site:(site "c4i_paid_sum" plan.spans.sum)
            ~threshold_site:(site "c4i_paid_threshold" plan.spans.payout_threshold)
            ~overflow_site:(site "c4i_paid_overflow" plan.spans.overflow)
            ~reject:"FC01 paid below minimum"
            ~overflow_reject:"FC01 output bound exceeded" ~success:validity)
    with
    | Ok fragment -> Ok fragment
    | Error fragment_error ->
        fragment_failure plan.spans.paid_loop "C4i context" fragment_error
  in
  let program =
    Cps_builder.program ~name:"CardaLog-C4i-FC01-live" ~params:[ "ctx" ]
      ~body:(Fragment.term paid) ()
  in
  let* source_map_locs =
    match Fragment.to_source_map_locs ~output_file paid with
    | Ok locs -> Ok locs
    | Error fragment_error -> fragment_failure plan.spans.finish "C4i source map" fragment_error
  in
  Ok { fragment = paid; program; source_map_locs }

let build_program candidate =
  let* plan = Plan.validate_and_rebuild candidate in
  let* lowered = build_lowered plan in
  Ok lowered.program

let lower = build_program

let make_input ~(plan : Plan.candidate) ~source_map_locs program : Backend.Backend_input.t =
  { program;
    source_files = [ { path = plan.filename; content = Some plan.source } ];
    field_strategy = Backend.Backend_input.No_fields;
    language_id;
    language_version;
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = Some (Cardalog_public_private.node_source_map_locs source_map_locs) }

let config () =
  let base = Backend.Backend_config.default () in
  { base with
    language_id;
    language_version;
    compiler_version = "cardalog-c4i";
    deterministic_seed = c4i_seed;
    emit_source_map = true;
    pretty = true;
    validate_semantics = false;
    residual_mode = Some Backend.Backend_artifacts.Residual }

let backend_error (plan : Plan.candidate) outcome message =
  let diagnostic =
    List.find_opt
      (fun (diagnostic : Backend.Diagnostic.t) ->
        diagnostic.severity = Backend.Diagnostic.Error)
      outcome.Backend.Compile.diagnostics
  in
  let message =
    match diagnostic with
    | Some diagnostic -> diagnostic.message
    | None -> message
  in
  error plan.spans.finish "CLOG-E2738"
    (Printf.sprintf "C4i backend rejected the live residual: %s" message)

let compile_with ?requested_optimization candidate =
  let* plan = Plan.validate_and_rebuild candidate in
  let* lowered = build_lowered plan in
  let input = make_input ~plan ~source_map_locs:lowered.source_map_locs lowered.program in
  let outcome = Backend.Compile.compile_from_cps ?requested_optimization (config ()) input in
  match outcome.Backend.Compile.artifacts with
  | None -> backend_error plan outcome "compile produced no C4i artifact"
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
             { uplc_text = artifacts.uplc_text;
               compact_uplc = compact;
               source_map;
               build_fingerprint = artifacts.build_fingerprint }
           in
           let metadata =
             { program_name = lowered.program.name;
               program_params = lowered.program.params;
               source_files =
                 List.map
                   (fun (source : Backend.Backend_input.source_file) ->
                     (source.path, source.content))
                   input.source_files;
               language_id = input.language_id;
               language_version = input.language_version;
               purpose = input.purpose;
               no_fields =
                 (match input.field_strategy with
                  | Backend.Backend_input.No_fields -> true
                  | Backend.Backend_input.Cabol_fields _ -> false) }
           in
           Ok
             { plan;
               outcome;
               metrics;
               artifacts = artifact_view;
               metadata;
               program_text = Cabol_cps.Cps_pp.program_to_string lowered.program;
               source_map_locs = lowered.source_map_locs }
       | None, _ -> backend_error plan outcome "compile produced no compact UPLC"
       | _, None -> backend_error plan outcome "compile produced no source map")

let compile __p1 =
  compile_with __p1

let compile_plan_with ?requested_optimization = compile_with ?requested_optimization

let compile_plan = compile_plan_with ?requested_optimization:None

let evaluate compiled data =
  match compiled.outcome.Backend.Compile.artifacts with
  | Some artifacts -> Backend.Eval_reference.evaluate_validator_with_data artifacts data
  | None -> Backend.Eval_reference.Unsupported "C4i compiled result has no artifact"

let pluc_cost ?apply compiled =
  Relcore.pluc_cost_of_outcome ?apply compiled.outcome

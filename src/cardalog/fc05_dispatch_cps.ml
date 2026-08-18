(** C6b — one live integer redeemer projection and two lazy exact branches. *)

module Plan = Fc05_dispatch_plan
module Backend = Cabol_backend
module Cps = Cabol_cps.Cps_ast
module Cps_builder = Backend.Cps_builder
module Fragment = Backend.Residual_sc_fragment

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
let c6b_scope = "cardalog-c6b-fc05-dispatch-live"
let c6b_seed = "cardalog-c6b-fc05-dispatch-live-v1"
let output_file = "fc05_dispatch_live.uplc"

let ( let* ) result f = match result with Ok value -> f value | Error _ as e -> e

let format_error = Plan.format_error
let string_of_error = format_error
let plan compiled = compiled.plan
let metrics compiled = compiled.metrics
let artifacts compiled = compiled.artifacts
let metadata compiled = compiled.metadata
let program_text compiled = compiled.program_text
let source_map_locs compiled = Some compiled.source_map_locs

let error span code message = Error { Plan.code; span; message }

let source_loc (span : Syntax.span) : Cabol_common.Ast.loc =
  let column value = max 0 (value - 1) in
  { filename = span.start_pos.filename; line_start = span.start_pos.line;
    line_end = span.end_pos.line; col_start = column span.start_pos.column;
    col_end = column span.end_pos.column }

let site stable_name span : Fragment.site =
  { Fragment.stable_name; loc = source_loc span }

let int_of_z span label value =
  if Z.sign value < 0 || Z.compare value (Z.of_int max_int) > 0 then
    error span "CLOG-E2765"
      (Printf.sprintf "%s is outside the supported lowering range: %s"
         label (Z.to_string value))
  else Ok (Z.to_int value)

(* The private Claim branch is still validated through its own Plan error
   contract before its owned fragment is built.  Keep that conversion bounded
   and preserve the standalone Claim diagnostic shape at this boundary. *)
let claim_int_of_z span label value =
  if Z.sign value < 0 || Z.compare value (Z.of_int max_int) > 0 then
    error span "CLOG-E2759"
      (Printf.sprintf "%s is outside the supported lowering range: %s"
         label (Z.to_string value))
  else Ok (Z.to_int value)

let fragment_failure span label fragment_error =
  error span "CLOG-E2765"
    (Printf.sprintf "%s: %s: %s" label
       (Fragment.error_code fragment_error)
       (Fragment.error_message fragment_error))

type lowered = { program : Cps.program; source_map_locs : Backend.Backend_input.source_map_locs }

let build_lowered (plan : Plan.candidate) =
  let* first_tag = int_of_z plan.spans.claim_branch "claim dispatch tag" plan.claim_tag in
  let* second_tag = int_of_z plan.spans.cancel_branch "cancel dispatch tag" plan.cancel_tag in
  let* scope =
    match Fragment.make_scope c6b_scope with
    | Ok scope -> Ok scope
    | Error e -> fragment_failure plan.spans.dispatch "C6b scope" e
  in
  let projection_site = site "c6b_redeemer_projection" plan.spans.projection in
  let* claim_minimum =
    claim_int_of_z plan.claim_plan.spans.payout_threshold "C5 minimum"
      plan.claim_plan.minimum
  in
  let* claim_deadline =
    claim_int_of_z plan.claim_plan.spans.validity "C5 deadline"
      plan.claim_plan.deadline
  in
  let* claim_max_outputs =
    claim_int_of_z plan.claim_plan.spans.overflow "C5 output cap"
      plan.claim_plan.max_outputs
  in
  let* dispatch =
    match
      Fragment.with_decoded_context ~purpose:Fragment.Guard_spending ~scope ~context_var:"ctx"
        ~decoder_use_site:projection_site
        ~stable_projection_site:(Some projection_site)
        ~reject:"FC05 dispatch tag unknown or malformed redeemer"
        ~body:(fun context ->
          let* claim =
            Fc05_claim_cps.build_decoded_fragment_internal ~context ~scope
              ~minimum:claim_minimum ~deadline:claim_deadline
              ~max_outputs:claim_max_outputs plan.claim_plan
          in
          let* cancel =
            Fc05_cancel_cps.build_decoded_fragment_internal ~context ~scope
              (* [validate_and_rebuild] revalidates the nested canonical
                 Cancel plan and proof-derived authority equality, so this
                 direct read is protected by the validated-plan invariant. *)
              ~credential:(Bytes.of_string plan.cancel_plan.custodian_authority)
              plan.cancel_plan
          in
          Fragment.dispatch_redeemer_int_in_context ~context ~first_tag
            ~first_branch_site:(site "c6b_claim_branch" plan.spans.claim_branch)
            ~first_branch:claim ~second_tag
            ~second_branch_site:(site "c6b_cancel_branch" plan.spans.cancel_branch)
            ~second_branch:cancel
            ~dispatch_site:(site "c6b_dispatch" plan.spans.dispatch)
            ~reject:"FC05 dispatch tag unknown or malformed redeemer")
    with
    | Ok fragment -> Ok fragment
    | Error e -> fragment_failure plan.spans.dispatch "C6b context" e
  in
  let program =
    Cps_builder.program ~name:"CardaLog-C6b-FC05-dispatch-live"
      ~params:[ "ctx" ] ~body:(Fragment.term dispatch) ()
  in
  let* source_map_locs =
    match Fragment.to_source_map_locs ~output_file dispatch with
    | Ok locs -> Ok locs
    | Error e -> fragment_failure plan.spans.dispatch "C6b source map" e
  in
  Ok { program; source_map_locs }

let make_input (plan : Plan.candidate) source_map_locs program =
  { Backend.Backend_input.program;
    source_files =
      [ { path = plan.filename; content = Some plan.source };
        { path = plan.claim_plan.filename; content = Some plan.claim_plan.source };
        { path = plan.cancel_plan.filename; content = Some plan.cancel_plan.source } ];
    field_strategy = Backend.Backend_input.No_fields; language_id; language_version;
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = Some source_map_locs }

let config () =
  let base = Backend.Backend_config.default () in
  { base with language_id; language_version; compiler_version = "cardalog-c6b";
    deterministic_seed = c6b_seed; emit_source_map = true; pretty = true;
    validate_semantics = false; residual_mode = Some Backend.Backend_artifacts.Residual }

let backend_error plan outcome message =
  let diagnostic =
    List.find_opt
      (fun (item : Backend.Diagnostic.t) -> item.severity = Backend.Diagnostic.Error)
      outcome.Backend.Compile.diagnostics
  in
  let detail = match diagnostic with Some item -> item.message | None -> message in
  error plan.Plan.spans.dispatch "CLOG-E2765"
    ("C6b backend rejected the live residual: " ^ detail)

let compile candidate =
  let* plan = Plan.validate_and_rebuild candidate in
  let* lowered = build_lowered plan in
  let input = make_input plan lowered.source_map_locs lowered.program in
  let outcome = Backend.Compile.compile_from_cps (config ()) input in
  match outcome.Backend.Compile.artifacts with
  | None -> backend_error plan outcome "compile produced no C6b artifact"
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
             { uplc_text = artifacts.uplc_text; compact_uplc = compact; source_map;
               build_fingerprint = artifacts.build_fingerprint }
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
           Ok { plan; outcome; metrics; artifacts = artifact_view;
                metadata; program_text = Cabol_cps.Cps_pp.program_to_string lowered.program;
                source_map_locs = lowered.source_map_locs }
       | None, _ -> backend_error plan outcome "compile produced no compact UPLC"
       | _, None -> backend_error plan outcome "compile produced no source map")

let compile_plan = compile

let read_flat_file path =
  try
    let input = open_in_bin path in
    let length = in_channel_length input in
    let bytes = really_input_string input length in
    close_in_noerr input;
    if length = 0 then None else Some (Bytes.of_string bytes)
  with Sys_error _ -> None

let flat_encode text =
  if not (Relcore.pluc_on_path ()) then None
  else
    let input_path = Filename.temp_file "cardalog_c6b_" ".uplc" in
    let output_path = Filename.temp_file "cardalog_c6b_" ".flat" in
    let cleanup () =
      (try Sys.remove input_path with Sys_error _ -> ());
      (try Sys.remove output_path with Sys_error _ -> ())
    in
    try
      let output = open_out input_path in
      output_string output text;
      close_out output;
      let command =
        Printf.sprintf "timeout 30 pluc --echo --output-format flat %s > %s 2>/dev/null"
          (Filename.quote input_path) (Filename.quote output_path)
      in
      let result = if Sys.command command = 0 then read_flat_file output_path else None in
      cleanup ();
      result
    with Sys_error _ -> cleanup (); None

let serialization compiled =
  let flat = flat_encode compiled.artifacts.uplc_text in
  let double_cbor_bytes =
    match flat with
    | None -> None
    | Some bytes ->
        Some (String.length (Cabol_common.Cip57.double_cbor_wrap_hex bytes) / 2)
  in
  { flat_bytes = Option.map Bytes.length flat; double_cbor_bytes }

let evaluate compiled data =
  match compiled.outcome.Backend.Compile.artifacts with
  | Some artifacts -> Backend.Eval_reference.evaluate_validator_with_data artifacts data
  | None -> Backend.Eval_reference.Unsupported "C6b compiled result has no artifact"

let pluc_cost ?apply compiled =
  Relcore.pluc_cost_of_outcome ?apply compiled.outcome

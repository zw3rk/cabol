module Plan = Bounded_auth_plan
module Backend = Cabol_backend
module C = Cabol_cps.Cps_ast
module Builder = Backend.Cps_builder
module Fragment = Backend.Residual_sc_fragment

type error = Plan.error
type artifact_metrics = { pretty_bytes : int; compact_bytes : int; source_map_bytes : int; build_fingerprint : string }
type artifact_view = { uplc_text : string; compact_uplc : string; source_map : string; build_fingerprint : string }
type compiled = {
  plan : Plan.candidate;
  outcome : Backend.Compile.compile_outcome;
  artifacts : artifact_view;
  metrics : artifact_metrics;
  program : C.program;
  source_map_locs : Backend.Backend_input.source_map_locs;
}

let ( let* ) r f = match r with Ok x -> f x | Error _ as e -> e
let format_error = Plan.format_error
let string_of_error = format_error
let plan compiled = compiled.plan
let artifacts compiled = compiled.artifacts
let metrics compiled = compiled.metrics
let compile_outcome compiled = compiled.outcome
let program_text compiled = Cabol_cps.Cps_pp.program_to_string compiled.program
let source_map_locs compiled = Some compiled.source_map_locs
let residual_mode compiled =
  Option.bind compiled.outcome.Backend.Compile.artifacts
    (fun artifact -> artifact.Backend.Backend_artifacts.residual_mode)

let source_loc (span : Syntax.span) : Cabol_common.Ast.loc =
  { filename = span.start_pos.filename; line_start = span.start_pos.line;
    line_end = span.end_pos.line; col_start = max 0 (span.start_pos.column - 1);
    col_end = max 0 (span.end_pos.column - 1) }

let site stable_name span : Fragment.site = { stable_name; loc = source_loc span }

let fragment_error plan label (error : Fragment.error) =
  Error
    ({
       code = "CLOG-LC2-E-CPS";
       span = plan.Plan.spans.finish;
       message =
         Printf.sprintf "%s: %s: %s" label (Fragment.error_code error)
           (Fragment.error_message error);
     }
      : Plan.error)

let build_lowered ?output_file ?(validate = true) plan =
  (* The decoded context is owned by [with_decoded_context]; keeping this
     callback in the bridge makes it impossible for lowering to substitute a
     host boolean for ScriptContext signatory inspection. *)
  let* () = if validate then Plan.validate plan else Ok () in
  let* scope =
    match Fragment.make_scope "cardalog-lc2-bounded-auth" with
    | Ok value -> Ok value
    | Error error -> fragment_error plan "scope" error
  in
  let* fragment =
    match Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending ~scope ~context_var:"ctx"
            ~decoder_use_site:(site "lc2_context_decode" plan.spans.signatory)
            ~stable_projection_site:(Some (site "lc2_signatory_site" plan.spans.signatory))
            ~reject:"LC2 malformed ScriptContext"
            ~body:(fun context ->
              match Fragment.unit_success ~scope ~site:(site "lc2_terminal_success" plan.spans.finish) with
              | Error error -> Error error
              | Ok finish ->
                  Fragment.bounded_authorized_signer_count_at_least_in_context ~d2_checks:false
                    ~context
                    ~authorized:plan.eligible_keys ~threshold:1
                    ?max_signatories:None
                    ~loop_site:(site "lc2_signatory_walk" plan.spans.signatory)
                    ~membership_site:(site "lc2_allow_minus_deny" plan.spans.allow)
                    ~sum_site:(site "lc2_deny_naf" plan.spans.naf)
                    ~threshold_site:(site "lc2_terminal_threshold" plan.spans.threshold)
                    ~overflow_site:(site "lc2_signatory_overflow" plan.spans.signatory)
                    ~reject:"LC2 authorization rejected"
                    ~overflow_reject:"LC2 signatory bound exceeded" ~success:finish)
    with
    | Ok value -> Ok value
    | Error error -> fragment_error plan "context fragment" error
  in
  let program = Builder.program ~name:"CardaLog-LC2-bounded-auth" ~params:[ "ctx" ]
      ~body:(Fragment.term fragment) () in
  let* source_map_locs =
    match
      Fragment.to_source_map_locs
        ~output_file:(Option.value output_file ~default:"bounded_auth.uplc")
        fragment
    with
    | Ok value -> Ok value
    | Error error -> fragment_error plan "source map" error
  in
  Ok (program, source_map_locs)

let build_program plan =
  let* program, _source_map_locs = build_lowered plan in
  Ok program

let lower = build_program

let config ~optimization =
  let base = Backend.Backend_config.default () in
  { base with language_id = "cardalog"; language_version = "0.0.0";
    compiler_version = "cardalog-lc2-bounded-auth";
    deterministic_seed = "cardalog-lc2-bounded-auth-v1";
    optimization;
    emit_source_map = true; pretty = true; residual_mode = Some Backend.Backend_artifacts.Residual }

let compile_internal ?requested_optimization ?output_file ~optimization ~validate plan =
  let* () = if validate then Plan.validate plan else Ok () in
  let* program, locs = build_lowered ?output_file ~validate:false plan in
  let input : Backend.Backend_input.t =
    { Backend.Backend_input.program;
      source_files = [ { path = plan.filename; content = Some plan.source } ];
      field_strategy = Backend.Backend_input.No_fields; language_id = "cardalog";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = Some (Cardalog_public_private.node_source_map_locs locs) }
  in
  let outcome = Backend.Compile.compile_from_cps ?requested_optimization (config ~optimization) input in
  match outcome.Backend.Compile.artifacts with
  | None ->
      let message =
        match List.find_opt (fun (d : Backend.Diagnostic.t) -> d.severity = Backend.Diagnostic.Error)
                outcome.diagnostics with
        | Some diagnostic -> diagnostic.message
        | None -> "backend produced no artifact"
      in
      Error
        ({
           code = "CLOG-LC2-E-BACKEND";
           span = plan.spans.finish;
           message =
             "shared backend rejected bounded-auth residual: " ^ message;
         }
          : Plan.error)
  | Some artifact ->
      (match artifact.uplc_compact_text, artifact.source_map_v3 with
       | Some compact, Some source_map ->
           let artifacts =
             { uplc_text = artifact.uplc_text; compact_uplc = compact;
               source_map; build_fingerprint = artifact.build_fingerprint } in
           let metrics =
             { pretty_bytes = String.length artifact.uplc_text;
               compact_bytes = String.length compact; source_map_bytes = String.length source_map;
               build_fingerprint = artifact.build_fingerprint } in
           Ok { plan; outcome; artifacts; metrics; program; source_map_locs = locs }
       | None, _ ->
           Error
             ({
                code = "CLOG-LC2-E-BACKEND";
                span = plan.spans.finish;
                message = "shared backend produced no compact UPLC";
              }
               : Plan.error)
       | _, None ->
           Error
             ({
                code = "CLOG-LC2-E-BACKEND";
                span = plan.spans.finish;
                message = "shared backend produced no source map";
              }
               : Plan.error))

let compile_with ?requested_optimization plan =
  match Cardalog_public_private.current () with
  | Some context ->
      compile_internal ?requested_optimization ~output_file:context.output_file
        ~optimization:context.optimization ~validate:false plan
  | None ->
      compile_internal ?requested_optimization ~optimization:Cabol_common.Optimization_level.default
        ~validate:true plan

let compile __p1 =
  compile_with __p1

let compile_plan_with ?requested_optimization = compile_with ?requested_optimization
let compile_plan = compile_plan_with ?requested_optimization:None

let evaluate compiled data =
  match compiled.outcome.Backend.Compile.artifacts with
  | Some artifact -> Backend.Eval_reference.evaluate_validator_with_data artifact data
  | None -> Backend.Eval_reference.Unsupported "LC2 compiled result has no artifact"

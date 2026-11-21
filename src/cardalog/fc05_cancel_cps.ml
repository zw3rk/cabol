(** C4j — signer-only lowering through the shared live ScriptContext fragment. *)

module Plan = Fc05_cancel_plan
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

let language_id = "cardalog"
let language_version = "0.0.0"
let c4j_scope = "cardalog-c4j-fc05-cancel-live"
let c4j_seed = "cardalog-c4j-fc05-cancel-live-v1"
let output_file = "fc05_cancel_live.uplc"

let ( let* ) = Fc_live_common.result_bind

let format_error = Plan.format_error
let string_of_error = format_error

(* L51 note: this one-line constructor stays local — it builds the Plan's
   nominal [error] record behind the plan's translucent interface (the
   shared Fc_live_common.error_scs cannot, across the .mli boundary). *)
let error span code message = Error { Plan.code; span; message }

(* L51: shared skeleton *)
let site stable_name span : Fragment.site = Fc_live_common.site stable_name span

let fragment_failure span label fragment_error =
  error span "CLOG-E2749"
    (Printf.sprintf "%s: %s: %s" label
       (Fragment.error_code fragment_error)
       (Fragment.error_message fragment_error))

let credential_from_proof (plan : Plan.candidate) =
  let fact_row_id =
    List.find_map
      (fun (relation : Reference_executor.relation) ->
        if relation.declaration.name = "custodian" then
          match relation.rows with
          | [ row ] -> Some row.id
          | _ -> None
        else None)
      plan.reference.relations
  in
  let signer_row_id =
    match plan.final_proof with
    | Reference_types.Rule_application { goals = [ signer; filtering ]; _ } ->
        (match signer.proof, filtering.proof with
         | Reference_types.External_signatory { row_id; fixture_index },
           Reference_types.Source_fact { predicate; row_id = fact_row; span } ->
             if fixture_index = Z.one && predicate = "custodian"
                && Some fact_row = fact_row_id
                && span = plan.spans.fact
             then Some row_id else None
         | _ -> None)
    | _ -> None
  in
  match signer_row_id with
  | None -> error plan.spans.rule "CLOG-E2749" "final proof has no exact signer/fact witness"
  | Some row_id ->
      let signer_value =
        List.find_opt
          (fun (row : Cardano_relations.external_row) -> row.id = row_id)
          plan.analysis.signatories.rows
      in
      (match signer_value, plan.custodian_fact.arguments with
       | Some row, [ term ] ->
           (match row.value, term.source, term.typ with
            (* FAM-2 (lane 91): the canonical custodian fact is a validated
               56-hex key literal; all three sides carry the 28 key bytes. *)
            | Fact_catalog.Named { type_name = signer_type; atom = signer_atom },
              Syntax.String_literal fact_hex,
              Checked.Named fact_type
              when signer_type = "payment_key_hash"
                   && fact_type = "payment_key_hash"
                   && (match Checked.decode_payment_key_hash_literal fact_hex with
                       | Ok fact_atom ->
                           signer_atom = fact_atom
                           && fact_atom = plan.custodian_authority
                       | Error _ -> false) ->
                Ok (Bytes.of_string signer_atom)
            | _ -> error plan.spans.fact "CLOG-E2749" "authoritative custodian fact is not exact")
       | _ -> error plan.spans.rule "CLOG-E2749" "authoritative signer row is not exact")

type lowered = {
  program : Cps.program;
  source_map_locs : Backend.Backend_input.source_map_locs;
}

let build_decoded_fragment_internal ~context ~scope ~credential
    (plan : Plan.candidate) =
  let* finish = Fragment.unit_success ~scope
      ~site:(site "c4j_finish" plan.spans.head) in
  Enrolled.signer_present_in_context ~bounds:Enrolled.bounds
    ~overflow_site:(site "c4j_cancel_signer" plan.spans.signer_goal)
    ~overflow_reject:"FC05 cancel signatories exceed enrolled bound"
    ~context ~pkh:credential
    ~site:(site "c4j_cancel_signer" plan.spans.signer_goal)
    ~reject:"FC05 cancel signer missing" ~success:finish ()

let build_fragment ~(scope : Fragment.scope) ~context_var (plan : Plan.candidate) =
  let* credential = credential_from_proof plan in
  let* finish =
    match Fragment.unit_success ~scope ~site:(site "c4j_finish" plan.spans.head) with
    | Ok fragment -> Ok fragment
    | Error fragment_error -> fragment_failure plan.spans.head "C4j finish" fragment_error
  in
  let* cancel =
    match
      Fragment.signer_present ~scope ~context_var ~pkh:credential
        ~site:(site "c4j_cancel_signer" plan.spans.signer_goal)
        ~reject:"FC05 cancel signer missing" ~success:finish
    with
    | Ok fragment -> Ok fragment
    | Error fragment_error ->
        fragment_failure plan.spans.signer_goal "C4j cancel signer" fragment_error
  in
  Ok cancel

let build_lowered (plan : Plan.candidate) =
  let* scope =
    match Fragment.make_scope c4j_scope with
    | Ok scope -> Ok scope
    | Error fragment_error -> fragment_failure plan.spans.rule "C4j scope" fragment_error
  in
  let* cancel = build_fragment ~scope ~context_var:"ctx" plan in
  let program =
    Cps_builder.program ~name:"CardaLog-C4j-FC05-cancel-live" ~params:[ "ctx" ]
      ~body:(Fragment.term cancel) ()
  in
  let* source_map_locs =
    match Fragment.to_source_map_locs ~output_file cancel with
    | Ok locs -> Ok locs
    | Error fragment_error -> fragment_failure plan.spans.rule "C4j source map" fragment_error
  in
  Ok { program; source_map_locs }

let build_program candidate =
  let* plan = Plan.validate_and_rebuild candidate in
  let* lowered = build_lowered plan in
  Ok lowered.program

let lower = build_program

let make_input ~(plan : Plan.candidate) ~source_map_locs program : Backend.Backend_input.t =
  { program;
    source_files = [ { path = plan.filename; content = Some plan.source } ];
    field_strategy = Backend.Backend_input.No_fields;
    language_id; language_version;
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = Some (Cardalog_public_private.node_source_map_locs source_map_locs) }

let config () =
  let base = Backend.Backend_config.default () in
  { base with language_id; language_version; compiler_version = "cardalog-c4j";
    deterministic_seed = c4j_seed; emit_source_map = true; pretty = true;
    validate_semantics = false; residual_mode = Some Backend.Backend_artifacts.Residual }

let backend_error plan outcome message =
  let diagnostic =
    List.find_opt
      (fun (item : Backend.Diagnostic.t) ->
        item.severity = Backend.Diagnostic.Error)
      outcome.Backend.Compile.diagnostics
  in
  let message = match diagnostic with Some item -> item.message | None -> message in
  error plan.Plan.spans.rule "CLOG-E2749"
    ("C4j backend rejected the live residual: " ^ message)

let compile_with ?requested_optimization candidate =
  let* plan = Plan.validate_and_rebuild candidate in
  let* lowered = build_lowered plan in
  let input = make_input ~plan ~source_map_locs:lowered.source_map_locs lowered.program in
  let outcome = Backend.Compile.compile_from_cps ?requested_optimization (config ()) input in
  match outcome.Backend.Compile.artifacts with
  | None -> backend_error plan outcome "compile produced no C4j artifact"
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
               source_files = [ (plan.filename, Some plan.source) ]; language_id;
               language_version; purpose = Some Cabol_kernel.Script_context.Spending;
               no_fields = true }
           in
           Ok
             { plan; outcome; metrics; artifacts = artifact_view; metadata;
               program_text = Cabol_cps.Cps_pp.program_to_string lowered.program;
               source_map_locs = lowered.source_map_locs }
       | None, _ -> backend_error plan outcome "compile produced no compact UPLC"
       | _, None -> backend_error plan outcome "compile produced no source map")

let compile __p1 =
  compile_with __p1

let plan compiled = compiled.plan
let metrics compiled = compiled.metrics
let artifacts compiled = compiled.artifacts
let metadata compiled = compiled.metadata
let program_text compiled = compiled.program_text
let source_map_locs (compiled : compiled) = Some compiled.source_map_locs

let evaluate compiled data =
  match compiled.outcome.Backend.Compile.artifacts with
  | Some artifacts -> Backend.Eval_reference.evaluate_validator_with_data artifacts data
  | None -> Backend.Eval_reference.Unsupported "C4j compiled result has no artifact"

let pluc_cost ?apply compiled =
  Relcore.pluc_cost_of_outcome ?apply compiled.outcome

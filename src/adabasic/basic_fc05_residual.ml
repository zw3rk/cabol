(** A4g-S2b checked-source live-context residual compiler. *)

module Core = Basic_core
module Fragment = Cabol_backend.Residual_sc_fragment
module Builder = Cabol_backend.Cps_builder
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Eval_reference = Cabol_backend.Eval_reference
module Runtime = Basic_signer_runtime
module Common_ast = Cabol_common.Ast

type validator = Claim | Cancel
type error = Syntax.error
type availability = Available of int | Unavailable of string
type measured_cost = { cpu : int; memory : int }
type execution_cost = Measured of measured_cost | Cost_unavailable of string
type output_artifacts = {
  pretty_uplc : string;
  compact_uplc : string;
  source_map : string;
  flat : bytes option;
  double_cbor_hex : string option;
  build_fingerprint : string;
  policy_identity : string;
  validator_name : string;
  residual_stamp : string;
}
type runtime_verdict =
  | Unit_success
  | Real_failure of string
  | Unsupported of string
type site = { name : string; span : Syntax.span }
type sizes = {
  pretty_uplc_bytes : int;
  compact_uplc_bytes : availability;
  source_map_bytes : availability;
  flat_uplc_bytes : availability;
  double_cbor_bytes : availability;
}
type evidence = {
  validator_name : string;
  purpose : string;
  residual_mode : string;
  runtime_parameters : string list;
  configured_parameters : string list;
  source_bound : Z.t option;
  semantic_sites : site list;
  unemitted_sites : site list;
  generated_names : string list;
  generated_locations : site list;
  generated_use_names : string list;
  generated_use_locations : site list;
  policy_identity : string;
  source_filename : string;
  source_content : string;
  fingerprint : string;
  cps_text : string;
  uplc_text : string;
  compact_uplc_text : string;
  source_map : string option;
  sizes : sizes;
}
type evaluation = Eval_reference.t

let backend_failure = "ABAS-A4G-FC05-BACKEND"
let malformed_core = "ABAS-A4G-FC05-CORE"
let parameter_error = "ABAS-A4G-FC05-PARAMETERS"
let unsupported_validator = "ABAS-A4G-FC05-VALIDATOR"
let canonical_envelope = "ABAS-A4G-FC05-ENVELOPE"
let error_to_string = Syntax.error_to_string
let key = String.lowercase_ascii
let ( let* ) = Result.bind

type claim_policy = { beneficiary : bytes; deadline : Z.t; minimum : Z.t }
type cancel_policy = { custodian : bytes }
type claim_sites = {
  bound : Z.t; loop : Syntax.span; projection : Syntax.span;
  filter : Syntax.span; sum : Syntax.span; accumulator_use : Syntax.span;
  threshold : Syntax.span; overflow : Syntax.span; signer : Syntax.span;
  validity : Syntax.span; accept : Syntax.span;
}
type plan = {
  kind : validator; contract : Core.contract; selected : Core.validator;
  filename : string; source : string; claim_policy : claim_policy option;
  cancel_policy : cancel_policy option; sites : claim_sites option;
  cancel_sites : (Syntax.span * Syntax.span) option;
}
type compiled = {
  plan : plan;
  artifacts : Artifacts.t;
  cps_text : string;
  locs : Input.source_map_locs;
}
type measurement = {
  evidence : evidence;
  runtime_verdict : runtime_verdict;
  execution_cost : execution_cost;
  sizes : sizes;
}

let error_at span code message = Error { Syntax.code; message; span }

let safe span f =
  try f () with
  | exn ->
      error_at span backend_failure
        (Printf.sprintf "A4g FC05 backend exception: %s" (Printexc.to_string exn))

let rec same_type left right =
  match left, right with
  | Core.Integer, Core.Integer | Core.Boolean, Core.Boolean
  | Core.ByteString, Core.ByteString | Core.PosixTime, Core.PosixTime
  | Core.Lovelace, Core.Lovelace | Core.PaymentKeyHash, Core.PaymentKeyHash
  | Core.Credential, Core.Credential | Core.TxOutput, Core.TxOutput -> true
  | Core.Enum l, Core.Enum r | Core.Record l, Core.Record r ->
      String.equal (key l.Core.name) (key r.Core.name)
  | Core.List (lr, le, lm), Core.List (rr, re, rm) ->
      String.equal (key lr.Core.name) (key rr.Core.name)
      && Z.equal lm rm && same_type le re
  | _ -> false

let same_binding (left : Core.binding) (right : Core.binding) =
  String.equal (key left.declared_name) (key right.declared_name)
  && left.kind = right.kind && same_type left.typ right.typ
  && left.span = right.span

let parameter_at validator index name typ =
  match List.nth_opt validator.Core.parameters index with
  | Some parameter
    when String.equal (key parameter.declared_name) (key name)
         && parameter.kind = Core.Parameter && same_type parameter.typ typ ->
      Ok parameter
  | Some parameter ->
      error_at parameter.span parameter_error
        (Printf.sprintf "parameter %S is not canonical %S"
           parameter.declared_name name)
  | None ->
      error_at validator.span parameter_error
        "FC05 validator parameter arity is not canonical"

let exact_parameters kind validator =
  let expected =
    match kind with
    | Claim ->
        [ "Beneficiary", Core.PaymentKeyHash; "Deadline", Core.PosixTime;
          "MinimumPaid", Core.Lovelace ]
    | Cancel -> [ "Custodian", Core.PaymentKeyHash ]
  in
  if List.length validator.Core.parameters <> List.length expected then
    error_at validator.span parameter_error
      "FC05 validator parameter arity is not canonical"
  else
    let rec loop index = function
      | [] -> Ok []
      | (name, typ) :: rest ->
          let* parameter = parameter_at validator index name typ in
          let* tail = loop (index + 1) rest in
          Ok (parameter :: tail)
    in
    loop 0 expected

let canonical_name expected actual =
  String.equal (key expected) (key actual)

let check_canonical_envelope (contract : Core.contract) =
  if not (canonical_name "RecoveryVault" contract.name) then
    error_at contract.span canonical_envelope
      "FC05 contract identity must be RecoveryVault"
  else if contract.functions <> [] then
    error_at contract.span canonical_envelope
      "FC05 canonical envelope does not admit FUNCTION declarations"
  else
    match contract.validators with
    | [ claim; cancel ]
      when canonical_name "Claim" claim.name
           && canonical_name "Cancel" cancel.name
           && claim.purpose = Core.Spending
           && cancel.purpose = Core.Spending ->
        Ok ()
    | claim :: _ when not (canonical_name "Claim" claim.name) ->
        error_at claim.span canonical_envelope
          "FC05 validators must be ordered Claim then Cancel"
    | _ :: cancel :: _ when not (canonical_name "Cancel" cancel.name) ->
        error_at cancel.span canonical_envelope
          "FC05 validators must be ordered Claim then Cancel"
    | [ claim; _ ] when claim.purpose <> Core.Spending ->
        error_at claim.span unsupported_validator
          "FC05 validators must have SPENDING purpose"
    | [ _; cancel ] when cancel.purpose <> Core.Spending ->
        error_at cancel.span unsupported_validator
          "FC05 validators must have SPENDING purpose"
    | _ ->
        error_at contract.span canonical_envelope
          "FC05 canonical envelope requires exactly Claim then Cancel"

let find_validator kind (contract : Core.contract) =
  let requested = match kind with Claim -> "Claim" | Cancel -> "Cancel" in
  match List.find_opt
          (fun (candidate : Core.validator) ->
             String.equal (key candidate.name) (key requested))
          contract.validators with
  | None ->
      error_at contract.span unsupported_validator
        (Printf.sprintf "FC05 source has no %s validator" requested)
  | Some validator when validator.purpose <> Core.Spending ->
      error_at validator.span unsupported_validator
        "FC05 validators must have SPENDING purpose"
  | Some validator -> Ok validator

let name_is (expression : Core.expr) (binding : Core.binding) =
  match expression.Core.node with
  | Core.Name actual when same_binding actual binding -> Ok ()
  | Core.Name _ ->
      error_at expression.span malformed_core
        "FC05 intrinsic operand binding is not canonical"
  | _ ->
      error_at expression.span malformed_core
        "FC05 intrinsic operand must be a visible name"

let exact_field_projection (expression : Core.expr) (output_binding : Core.binding) =
  match expression.Core.node with
  | Core.Field_projection (receiver, field)
    when String.equal (key field.field_name) "lovelace"
         && field.typ = Core.Lovelace ->
      (match receiver.Core.node with
       | Core.Name actual when same_binding actual output_binding -> Ok ()
       | _ ->
           error_at expression.span malformed_core
             "FC05 Lovelace projection receiver is not the loop binding")
  | _ ->
      error_at expression.span malformed_core
        "FC05 contribution is not the exact Lovelace projection"

let claim_shape validator parameters =
  match validator.Core.body, parameters with
  | [ { node = Core.Declare paid; _ };
      { node = Core.Reduce_transaction_outputs reduction; _ };
      { node = Core.Require signer; span = signer_span; _ };
      { node = Core.Require validity; span = validity_span; _ };
      { node = Core.Require threshold; span = threshold_span; _ };
      { node = Core.Accept; span = accept_span; _ } ],
    [ beneficiary; deadline; minimum ] ->
      if paid.kind <> Core.Dim || paid.typ <> Core.Lovelace
         || not (same_binding paid reduction.accumulator) then
        error_at reduction.sum_span malformed_core
          "FC05 Paid is not the single unassigned Lovelace DIM target"
      else
        let* () = exact_field_projection reduction.contribution reduction.output in
        (match reduction.predicate.Core.node with
         | Core.Output_paid_to { output; beneficiary = actual_beneficiary } ->
             let* () = name_is output reduction.output in
             let* () = name_is actual_beneficiary beneficiary in
             (match signer.Core.node, validity.Core.node, threshold.Core.node with
              | Core.Transaction_signed_by { signer = actual_signer },
                Core.Transaction_validity_starts_at_or_after
                  { deadline = actual_deadline },
                Core.Binary (Core.Greater_equal, actual_paid, actual_minimum) ->
                  let* () = name_is actual_signer beneficiary in
                  let* () = name_is actual_deadline deadline in
                  let* () = name_is actual_paid paid in
                  let* () = name_is actual_minimum minimum in
                  Ok { bound = reduction.max_outputs; loop = reduction.loop_span;
                       projection = reduction.contribution.span;
                       filter = reduction.predicate.span; sum = reduction.sum_span;
                       accumulator_use = reduction.accumulator_use_span;
                       threshold = threshold_span; overflow = reduction.bound_span;
                       signer = signer_span; validity = validity_span;
                       accept = accept_span }
              | _ ->
                  error_at validator.span malformed_core
                    "FC05 Claim REQUIRE shape is not canonical")
         | _ ->
             error_at reduction.predicate.span malformed_core
               "FC05 filter is not OUTPUT_PAID_TO(Output, Beneficiary)")
  | _ ->
      error_at validator.span malformed_core
        "FC05 Claim body must be DIM, reduction, three REQUIREs, ACCEPT"

let cancel_shape validator parameter =
  match validator.Core.body with
  | [ { node = Core.Require expression; span = signer_span; _ };
      { node = Core.Accept; span = accept; _ } ] ->
      (match expression.Core.node with
       | Core.Transaction_signed_by { signer } ->
           let* () = name_is signer parameter in Ok (signer_span, accept)
       | _ ->
           error_at expression.span malformed_core
             "FC05 Cancel requires TRANSACTION_SIGNED_BY(Custodian)")
  | _ ->
      error_at validator.span malformed_core
        "FC05 Cancel body must be REQUIRE signer followed by ACCEPT"

let checked_plan kind ~filename ~source contract policy =
  let* () = check_canonical_envelope contract in
  let* selected = find_validator kind contract in
  let* parameters = exact_parameters kind selected in
  match kind, parameters, policy with
  | Claim, [ beneficiary; deadline; minimum ],
    `Claim (beneficiary_bytes, deadline_z, minimum_z) ->
      let* sites = claim_shape selected [ beneficiary; deadline; minimum ] in
      Ok { kind; contract; selected; filename; source;
           claim_policy = Some { beneficiary = Bytes.copy beneficiary_bytes;
                                 deadline = deadline_z; minimum = minimum_z };
           cancel_policy = None; sites = Some sites; cancel_sites = None }
  | Cancel, [ custodian ], `Cancel custodian_bytes ->
      let* signer_span, accept_span = cancel_shape selected custodian in
      Ok { kind; contract; selected; filename; source; claim_policy = None;
           cancel_policy = Some { custodian = Bytes.copy custodian_bytes };
           sites = None; cancel_sites = Some (signer_span, accept_span) }
  | _ ->
      error_at selected.span parameter_error
        "FC05 configured policy does not match the selected validator"

let checked_int span label value =
  if Z.sign value < 0 || not (Z.fits_int value) then
    error_at span parameter_error
      (Printf.sprintf "%s must be a bounded non-negative integer" label)
  else Ok (Z.to_int value)

let fragment_site name span : Fragment.site =
  { stable_name = name; loc = Runtime.backend_loc span }

let fragment_result span result =
  Result.map_error
    (fun e ->
      { Syntax.code = backend_failure; span;
        message = Fragment.error_code e ^ ": " ^ Fragment.error_message e })
    result

let lower plan =
  let scope_name =
    match plan.kind with
    | Claim -> "adabasic-a4g-fc05-claim"
    | Cancel -> "adabasic-a4g-fc05-cancel"
  in
  let* scope = fragment_result plan.selected.span (Fragment.make_scope scope_name) in
  let accept_span =
    match List.rev plan.selected.body with
    | { span; _ } :: _ -> span
    | [] -> plan.selected.span
  in
  let* success = fragment_result accept_span
    (Fragment.unit_success ~scope ~site:(fragment_site "accept" accept_span)) in
  match plan.kind, plan.claim_policy, plan.cancel_policy, plan.sites,
        plan.cancel_sites with
  | Cancel, None, Some policy, None, Some (signer_span, _) ->
      let* parameters = exact_parameters Cancel plan.selected in
      let parameter =
        match parameters with
        | [ parameter ] -> Ok parameter
        | _ -> error_at plan.selected.span parameter_error
            "FC05 Cancel parameter association is incomplete"
      in
      let* parameter = parameter in
      let* _, _ = cancel_shape plan.selected parameter in
      let* fragment = fragment_result signer_span
        (Fragment.signer_present ~scope ~context_var:"ctx"
           ~pkh:policy.custodian ~site:(fragment_site "signer" signer_span)
           ~reject:"AdaBasic Cancel signer REQUIRE failed" ~success) in
      Ok (Builder.program ~name:"RecoveryVault-fc05-cancel" ~params:["ctx"]
            ~body:(Fragment.term fragment) (), fragment)
  | Claim, Some policy, None, Some sites, None ->
      let* deadline = checked_int sites.validity "Deadline" policy.deadline in
      let* minimum = checked_int sites.threshold "MinimumPaid" policy.minimum in
      let* max_outputs = checked_int sites.overflow "UP TO" sites.bound in
      let* fragment = fragment_result sites.signer
        (Fragment.with_decoded_context ~scope ~context_var:"ctx"
           ~decoder_use_site:(fragment_site "signer" sites.signer)
           ~stable_projection_site:None
           ~reject:"AdaBasic Claim signer REQUIRE failed"
           ~body:(fun context ->
             let* paid =
               Fragment.bounded_value_paid_to_at_least_in_context ~context
                 ~beneficiary_credential:policy.beneficiary ~minimum ~max_outputs
                 ~loop_site:(fragment_site "loop" sites.loop)
                 ~projection_site:(fragment_site "projection" sites.projection)
                 ~filter_site:(fragment_site "filter" sites.filter)
                 ~sum_site:(fragment_site "sum" sites.sum)
                 ~threshold_site:(fragment_site "threshold" sites.threshold)
                 ~overflow_site:(fragment_site "overflow" sites.overflow)
                 ~reject:"AdaBasic Claim paid REQUIRE failed"
                 ~overflow_reject:"AdaBasic Claim transaction output overflow"
                 ~success in
             let* valid =
               Fragment.validity_starts_at_or_after_in_context ~context
                 ~deadline ~site:(fragment_site "validity" sites.validity)
                 ~reject:"AdaBasic Claim validity REQUIRE failed" ~success:paid in
             Fragment.signer_present_in_context ~context
               ~pkh:policy.beneficiary
               ~site:(fragment_site "signer" sites.signer)
               ~reject:"AdaBasic Claim signer REQUIRE failed" ~success:valid)) in
      Ok (Builder.program ~name:"RecoveryVault-fc05-claim" ~params:["ctx"]
            ~body:(Fragment.term fragment) (), fragment)
  | _ -> error_at plan.selected.span malformed_core "FC05 plan association is incomplete"

let backend_input plan program locs =
  { Input.program; source_files = [{ path = plan.filename; content = Some plan.source }];
    field_strategy = Input.No_fields; language_id = "adabasic";
    language_version = "a4g-fc05-s2b";
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = Some locs }

let backend_config () =
  let c = Config.default () in
  { c with language_id = "adabasic"; language_version = "a4g-fc05-s2b";
    compiler_version = "adabasic-a4g-fc05-s2b";
    deterministic_seed = "adabasic-a4g-fc05-s2b";
    emit_source_map = true; residual_mode = Some Artifacts.Residual }

let compile_plan plan =
  let* program, fragment = lower plan in
  let* locs = fragment_result plan.selected.span
    (Fragment.to_source_map_locs ~output_file:(plan.filename ^ ".uplc") fragment) in
  let outcome = Compile.compile_from_cps (backend_config ())
    (backend_input plan program locs) in
  match outcome.artifacts with
  | Some artifacts ->
      Ok { plan; artifacts; cps_text = Cabol_cps.Cps_pp.program_to_string program;
           locs }
  | None ->
      let detail = String.concat "\n"
        (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics) in
      error_at plan.selected.span backend_failure
        (if detail = "" then "FC05 backend produced no artifact"
         else "FC05 backend produced no artifact: " ^ detail)

let compile kind ~filename ~source policy =
  let span = { Syntax.start = { filename; line = 1; column = 0 };
               stop = { filename; line = 1; column = 0 } } in
  safe span (fun () ->
    let* contract = Basic_check.check_source ~filename source in
    let* plan = checked_plan kind ~filename ~source contract policy in
    compile_plan plan)

let compile_claim_source ~filename ~source ~beneficiary ~deadline ~minimum =
  compile Claim ~filename ~source
    (`Claim (Bytes.copy beneficiary, deadline, minimum))

let compile_cancel_source ~filename ~source ~custodian =
  compile Cancel ~filename ~source (`Cancel (Bytes.copy custodian))

let availability_of_option f = function
  | Some value -> Available (f value)
  | None -> Unavailable "backend did not emit this artifact"

let span_of_backend_loc (loc : Common_ast.loc) : Syntax.span =
  { Syntax.start =
      { filename = loc.filename; line = loc.line_start; column = loc.col_start };
    stop =
      { filename = loc.filename; line = loc.line_end; column = loc.col_end } }

let span_key (span : Syntax.span) =
  Printf.sprintf "%s:%d:%d-%d:%d" span.start.filename span.start.line
    span.start.column span.stop.line span.stop.column

let claim_site_key (sites : claim_sites) =
  [ "bound=" ^ Z.to_string sites.bound;
    "loop=" ^ span_key sites.loop;
    "projection=" ^ span_key sites.projection;
    "filter=" ^ span_key sites.filter;
    "sum=" ^ span_key sites.sum;
    "accumulator-use=" ^ span_key sites.accumulator_use;
    "threshold=" ^ span_key sites.threshold;
    "overflow=" ^ span_key sites.overflow;
    "signer=" ^ span_key sites.signer;
    "validity=" ^ span_key sites.validity;
    "accept=" ^ span_key sites.accept ]

let policy_identity plan =
  let selected_parameters =
    List.map
      (fun (parameter : Core.binding) ->
        String.concat ":"
          [ parameter.declared_name; Core.typ_name parameter.typ;
            span_key parameter.span ])
      plan.selected.parameters
  in
  let checked_sites =
    match plan.sites with
    | Some sites -> claim_site_key sites
    | None ->
        (match plan.cancel_sites with
         | Some (signer, accept) ->
             [ "signer=" ^ span_key signer; "accept=" ^ span_key accept ]
         | None -> [])
  in
  let configured =
    match plan.claim_policy, plan.cancel_policy with
    | Some policy, None ->
        [ "beneficiary=" ^
            Digest.to_hex (Digest.string (Bytes.to_string policy.beneficiary));
          "deadline=" ^ Z.to_string policy.deadline;
          "minimum=" ^ Z.to_string policy.minimum ]
    | None, Some policy ->
        [ "custodian=" ^
            Digest.to_hex (Digest.string (Bytes.to_string policy.custodian)) ]
    | _ -> []
  in
  Digest.to_hex
    (Digest.string
       (String.concat "|"
          ([ "fc05-s2b"; plan.filename; plan.source; plan.contract.name;
             Core.purpose_name plan.selected.purpose; plan.selected.name ]
           @ selected_parameters @ checked_sites @ configured)))

let artifact_evidence compiled =
  let artifacts = compiled.artifacts in
  let compact = Option.value ~default:artifacts.uplc_text artifacts.uplc_compact_text in
  let semantic_sites =
    match compiled.plan.sites, compiled.plan.cancel_sites with
    | None, Some (signer, accept) ->
        [ { name = "signer"; span = signer };
          { name = "accept"; span = accept } ]
    | Some s, None ->
        [ { name = "loop"; span = s.loop }; { name = "projection"; span = s.projection };
          { name = "filter"; span = s.filter }; { name = "sum"; span = s.sum };
          { name = "accumulator-use"; span = s.accumulator_use };
          { name = "threshold"; span = s.threshold };
          { name = "overflow"; span = s.overflow };
          { name = "signer"; span = s.signer };
          { name = "validity"; span = s.validity };
          { name = "accept"; span = s.accept } ]
    | _ -> []
  in
  let all_sites =
    match compiled.plan.sites, compiled.plan.cancel_sites with
    | Some s, None ->
        [ { name = "loop"; span = s.loop }; { name = "projection"; span = s.projection };
          { name = "filter"; span = s.filter }; { name = "sum"; span = s.sum };
          { name = "accumulator-use"; span = s.accumulator_use };
          { name = "threshold"; span = s.threshold }; { name = "overflow"; span = s.overflow };
          { name = "signer"; span = s.signer }; { name = "validity"; span = s.validity };
          { name = "accept"; span = s.accept } ]
    | _ -> semantic_sites
  in
  let generated_names, generated_locations =
    Basic_source_map_evidence.project ~source_map:compiled.artifacts.source_map_v3
      ~use_site_names:compiled.locs.use_site_names ~loc_map:compiled.locs.loc_map
  in
  let generated_locations =
    List.map
      (fun (name, loc) -> { name; span = span_of_backend_loc loc })
      generated_locations
  in
  let generated_use_names = compiled.locs.use_site_names in
  let generated_use_locations =
    List.map
      (fun (name, loc) -> { name; span = span_of_backend_loc loc })
      compiled.locs.use_locs
  in
  let unemitted_sites =
    match compiled.plan.sites with
    | Some sites -> [ { name = "accumulator-use"; span = sites.accumulator_use } ]
    | None -> []
  in
  let configured_parameters =
    match compiled.plan.kind with
    | Claim -> [ "Beneficiary"; "Deadline"; "MinimumPaid" ]
    | Cancel -> [ "Custodian" ]
  in
  { validator_name = compiled.plan.selected.name; purpose = "Spending";
    residual_mode = "Residual"; runtime_parameters = ["ctx"];
    configured_parameters; source_bound = Option.map (fun s -> s.bound) compiled.plan.sites;
    semantic_sites = all_sites; unemitted_sites; generated_names;
    generated_locations; generated_use_names; generated_use_locations;
    policy_identity = policy_identity compiled.plan;
    source_filename = compiled.plan.filename;
    source_content = compiled.plan.source; fingerprint = artifacts.build_fingerprint;
    cps_text = compiled.cps_text; uplc_text = artifacts.uplc_text;
    compact_uplc_text = compact; source_map = artifacts.source_map_v3;
    sizes = {
      pretty_uplc_bytes = String.length artifacts.uplc_text;
      compact_uplc_bytes = availability_of_option String.length artifacts.uplc_compact_text;
      source_map_bytes = availability_of_option String.length artifacts.source_map_v3;
      flat_uplc_bytes = Unavailable "PluC flat measurement is an external effect";
      double_cbor_bytes = Unavailable "flat UPLC unavailable";
    } }

let evaluate_data compiled data =
  safe compiled.plan.selected.span (fun () ->
    Ok (Eval_reference.evaluate_validator_with_data compiled.artifacts data))

let validator_kind compiled = compiled.plan.kind

type process_capture = { status : Unix.process_status; stdout : string; stderr : string }

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let bounded_read_file path =
  let input = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr input)
    (fun () ->
      let limit = 4 * 1024 * 1024 in
      let buffer = Buffer.create 1024 in
      let rec loop count =
        if count >= limit then Error "subprocess output exceeded 4 MiB"
        else
          try
            Buffer.add_char buffer (input_char input);
            loop (count + 1)
          with End_of_file -> Ok (Buffer.contents buffer)
      in
      loop 0)

let waitpid_nointr pid =
  let rec loop () =
    try Unix.waitpid [] pid with
    | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  in
  loop ()

let create_process_with_timeout argv stdin_fd stdout_fd stderr_fd =
  try Unix.create_process "timeout" argv stdin_fd stdout_fd stderr_fd with
  | Unix.Unix_error ((Unix.ENOENT | Unix.ENOTDIR), _, _) ->
      Unix.create_process "gtimeout" argv stdin_fd stdout_fd stderr_fd

let run_pluc ~arguments uplc_text =
  let input_path = Filename.temp_file "adabasic_fc05_" ".uplc" in
  let stdout_path = Filename.temp_file "adabasic_fc05_" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic_fc05_" ".stderr" in
  let paths = [ input_path; stdout_path; stderr_path ] in
  let cleanup () =
    List.iter (fun path -> try Sys.remove path with Sys_error _ -> ()) paths
  in
  Fun.protect ~finally:cleanup (fun () ->
    let output = open_out_bin input_path in
    Fun.protect ~finally:(fun () -> close_out_noerr output)
      (fun () -> output_string output uplc_text);
    let child = ref None in
    let stdin_fd = ref None in
    let stdout_fd = ref None in
    let stderr_fd = ref None in
    let close_fd fd_ref =
      match !fd_ref with
      | None -> ()
      | Some fd -> fd_ref := None; close_noerr fd
    in
    Fun.protect
      ~finally:(fun () ->
        close_fd stdin_fd;
        close_fd stdout_fd;
        close_fd stderr_fd;
        match !child with
        | None -> ()
        | Some pid ->
            (try ignore (waitpid_nointr pid) with Unix.Unix_error _ -> ());
            child := None)
      (fun () ->
        let input = Unix.openfile input_path [Unix.O_RDONLY] 0o600 in
        stdin_fd := Some input;
        let output =
          Unix.openfile stdout_path
            [Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC] 0o600
        in
        stdout_fd := Some output;
        let errors =
          Unix.openfile stderr_path
            [Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC] 0o600
        in
        stderr_fd := Some errors;
        let argv =
          Array.of_list
            ([ "timeout"; "-k"; "2s"; "20s"; "pluc"; "--timeout"; "15" ]
             @ arguments @ [input_path])
        in
        let pid = create_process_with_timeout argv input output errors in
        child := Some pid;
        close_fd stdin_fd;
        close_fd stdout_fd;
        close_fd stderr_fd;
        let _, status = waitpid_nointr pid in
        child := None;
        match bounded_read_file stdout_path, bounded_read_file stderr_path with
        | Ok stdout, Ok stderr -> Ok { status; stdout; stderr }
        | Error message, _ | _, Error message -> Error message))

let status_code = function Unix.WEXITED code -> code | _ -> -1

let flat_measure uplc_text =
  try
    match run_pluc ~arguments:["--echo"; "--output-format"; "flat"] uplc_text with
    | Error reason -> Error reason
    | Ok capture when status_code capture.status <> 0 ->
        Error (Printf.sprintf "pluc flat encoding exited %d: %s"
                 (status_code capture.status) (String.trim capture.stderr))
    | Ok capture when String.length capture.stdout = 0 ->
        Error "pluc flat encoding produced empty output"
    | Ok capture -> Ok (Bytes.of_string capture.stdout)
  with exn ->
    Error (Printf.sprintf "pluc flat encoding exception: %s"
             (Printexc.to_string exn))

let output_artifacts ?(emit_flat = false) compiled =
  let artifacts = compiled.artifacts in
  let compact = artifacts.uplc_compact_text in
  let source_map = artifacts.source_map_v3 in
  match compact, source_map with
  | None, _ -> Error "backend did not emit compact UPLC"
  | _, None -> Error "backend did not emit a V3 source map"
  | Some _compact_uplc, Some source_map when source_map = "" ->
      Error "backend emitted an empty V3 source map"
  | Some compact_uplc, Some source_map ->
      let finish flat double_cbor_hex =
        Ok { pretty_uplc = artifacts.uplc_text; compact_uplc; source_map;
             flat; double_cbor_hex; build_fingerprint = artifacts.build_fingerprint;
             policy_identity = policy_identity compiled.plan;
             validator_name = compiled.plan.selected.name;
             residual_stamp =
               Cabol_backend.Backend_artifacts.cli_stamp_of_option
                 artifacts.residual_mode }
      in
      if not emit_flat then finish None None
      else
        match flat_measure artifacts.uplc_text with
        | Error reason -> Error reason
        | Ok flat ->
            let double_cbor_hex =
              Cabol_common.Cip57.double_cbor_wrap_hex flat
            in
            finish (Some flat) (Some double_cbor_hex)

let replace_all ~needle ~replacement text =
  let needle_length = String.length needle in
  if needle_length = 0 then text
  else
    let text_length = String.length text in
    let buffer = Buffer.create text_length in
    let rec scan index =
      if index >= text_length then ()
      else if index + needle_length <= text_length
              && String.sub text index needle_length = needle then
        (Buffer.add_string buffer replacement; scan (index + needle_length))
      else (Buffer.add_char buffer text.[index]; scan (index + 1))
    in
    scan 0; Buffer.contents buffer

let data_constant data =
  let rendered =
    Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_constant
      (Cabol_uplc.Uplc_ast.Data data)
  in
  List.fold_left
    (fun text (lower, upper) -> replace_all ~needle:lower ~replacement:upper text)
    rendered
    ["(constr ", "(Constr "; "(map [", "(Map ["; "(list [", "(List [";
     "(i ", "(I "; "(b #", "(B #"]

let positive_int_after text marker start =
  let length = String.length text in
  let marker_length = String.length marker in
  let rec find index =
    if index + marker_length > length then None
    else if String.sub text index marker_length <> marker then find (index + 1)
    else
      let rec skip position =
        if position < length && (text.[position] = ' ' || text.[position] = '\t')
        then skip (position + 1) else position
      in
      let first = skip (index + marker_length) in
      let rec digits position =
        if position < length && text.[position] >= '0' && text.[position] <= '9'
        then digits (position + 1) else position
      in
      let last = digits first in
      if last = first then None
      else
        let value = Z.of_string (String.sub text first (last - first)) in
        if Z.sign value > 0 && Z.fits_int value then Some (Z.to_int value)
        else None
  in
  find start

let parse_cost text =
  match positive_int_after text "cpu:" 0, positive_int_after text "mem:" 0 with
  | Some cpu, Some memory -> Some { cpu; memory }
  | _ -> None

let cost_measure uplc_text data =
  let argument = data_constant data in
  match run_pluc ~arguments:["--costs-stdout"; "--arg"; argument] uplc_text with
  | Error reason -> Cost_unavailable reason
  | Ok capture when status_code capture.status <> 0 ->
      Cost_unavailable
        (Printf.sprintf "pluc cost measurement exited %d: %s"
           (status_code capture.status) (String.trim capture.stderr))
  | Ok capture ->
      (match parse_cost capture.stdout with
       | Some cost -> Measured cost
       | None -> Cost_unavailable "pluc emitted no positive cpu/mem cost line")

let measure_data compiled data =
  safe compiled.plan.selected.span (fun () ->
    let evidence = artifact_evidence compiled in
    let outcome = Eval_reference.evaluate_validator_with_data compiled.artifacts data in
    let runtime_verdict =
      match outcome with
      | Eval_reference.Success (Eval_reference.VConst Cabol_uplc.Uplc_ast.Unit) ->
          Unit_success
      | Eval_reference.Success _ -> Unsupported "reference evaluator returned non-unit success"
      | Eval_reference.Failure message -> Real_failure message
      | Eval_reference.Unsupported message -> Unsupported message
    in
    let flat_uplc_bytes, double_cbor_bytes =
      match flat_measure compiled.artifacts.uplc_text with
      | Error reason -> Unavailable reason, Unavailable reason
      | Ok bytes ->
          let wrapped = Cabol_common.Cip57.double_cbor_wrap_hex bytes in
          Available (Bytes.length bytes), Available (String.length wrapped / 2)
    in
    let sizes = { evidence.sizes with flat_uplc_bytes; double_cbor_bytes } in
    let execution_cost =
      match runtime_verdict with
      | Unit_success -> cost_measure compiled.artifacts.uplc_text data
      | Real_failure _ -> Cost_unavailable "accepting cost only; runtime was Failure"
      | Unsupported _ -> Cost_unavailable "accepting cost only; runtime was Unsupported"
    in
    Ok { evidence; runtime_verdict; execution_cost; sizes })

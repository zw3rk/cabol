(** A4h checked-source FC01 residual.

    The source is checked first and then admitted only when it is the exact
    typed Fc01Vesting wedge.  Beneficiary and Deadline are policy inputs;
    TxSigners and TxValidityLower are deliberately not host values.  They are
    obtained from the supplied live ScriptContext by [Residual_sc_fragment]. *)

module Core = Basic_core
module Fragment = Cabol_backend.Residual_sc_fragment
module Builder = Cabol_backend.Cps_builder
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Eval_reference = Cabol_backend.Eval_reference
module Common_ast = Cabol_common.Ast
module Runtime = Basic_signer_runtime

type error = Syntax.error
type availability = Available of int | Unavailable of string
type site = { name : string; span : Syntax.span }
type sizes = {
  pretty_uplc_bytes : int;
  compact_uplc_bytes : availability;
  source_map_bytes : availability;
  flat_uplc_bytes : availability;
  double_cbor_bytes : availability;
}
type policy = { beneficiary : bytes; deadline : Z.t }
(* 2026-08-22 adversarial review item 4: a source may STATE its
   specialization — a 56-hex literal at the Beneficiary operand or an
   integer literal (posix-ms) at the Deadline operand. Stated values must
   flow into the compiled policy: the CLI specialization has to agree with
   them exactly, or the compile is a loud located refusal — never a
   silently-ignored source. *)
type source_specialization = {
  beneficiary : (bytes * Syntax.span) option;
  deadline : (Z.t * Syntax.span) option;
}
type checked_sites = {
  decoder : Syntax.span;
  signer : Syntax.span;
  validity : Syntax.span;
  accept : Syntax.span;
}
type plan = {
  contract : Core.contract;
  validator : Core.validator;
  list_type_name : string;
  max_signatories : int;
  policy : policy;
  source_specialization : source_specialization;
  sites : checked_sites;
  filename : string;
  source : string;
}
type compiled = {
  plan : plan;
  artifacts : Artifacts.t;
  cps_text : string;
  locs : Input.source_map_locs;
}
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
type evaluation = Eval_reference.t
type measured_cost = { cpu : int; memory : int }
type execution_cost = Measured of measured_cost | Cost_unavailable of string
type runtime_verdict =
  | Unit_success
  | Real_failure of string
  | Unsupported of string
type evidence = {
  validator_name : string;
  purpose : string;
  residual_mode : string;
  runtime_parameters : string list;
  configured_parameters : string list;
  list_type_name : string;
  max_signatories : int;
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
type measurement = {
  evidence : evidence;
  runtime_verdict : runtime_verdict;
  execution_cost : execution_cost;
  sizes : sizes;
}

let parameter_error = "ABAS-A4H-FC01-PARAMETERS"
let malformed_core = "ABAS-A4H-FC01-CORE"
let canonical_envelope = "ABAS-A4H-FC01-ENVELOPE"
let unsupported_validator = "ABAS-A4H-FC01-VALIDATOR"
let bound_error = "ABAS-A4H-FC01-BOUND"
let backend_failure = "ABAS-A4H-FC01-BACKEND"
let error_to_string = Syntax.error_to_string
let ( let* ) = Result.bind
let key = String.lowercase_ascii

let error_at span code message = Error { Syntax.code; message; span }

let fallback_span filename =
  { Syntax.start = { filename; line = 1; column = 0 };
    stop = { filename; line = 1; column = 0 } }

let safe span f =
  try f () with
  | exn ->
      error_at span backend_failure
        (Printf.sprintf "A4h FC01 backend exception: %s" (Printexc.to_string exn))

let same_type left right =
  let rec equal left right =
    match left, right with
    | Core.Integer, Core.Integer
    | Core.Boolean, Core.Boolean
    | Core.ByteString, Core.ByteString
    | Core.PosixTime, Core.PosixTime
    | Core.PaymentKeyHash, Core.PaymentKeyHash
    | Core.Credential, Core.Credential -> true
    | Core.Enum l, Core.Enum r | Core.Record l, Core.Record r ->
        String.equal (key l.Core.name) (key r.Core.name)
    | Core.List (lr, le, lm), Core.List (rr, re, rm) ->
        String.equal (key lr.Core.name) (key rr.Core.name)
        && Z.equal lm rm && equal le re
    | _ -> false
  in
  equal left right

let same_binding (left : Core.binding) (right : Core.binding) =
  String.equal (key left.Core.declared_name) (key right.Core.declared_name)
  && left.Core.kind = right.Core.kind
  && same_type left.Core.typ right.Core.typ
  && left.Core.span = right.Core.span

(* 2026-08-22 adversarial review item 5: near-miss refusals name the
   canonical operand, so a user whose (semantically equivalent) reorder or
   substitution is refused understands which boundary fired. *)
let name_operand expected (expression : Core.expr) =
  match expression.Core.node with
  | Core.Name actual when same_binding actual expected -> Ok ()
  | Core.Name _ ->
      error_at expression.Core.span malformed_core
        (Printf.sprintf
           "FC01 intrinsic operand must be the canonical parameter %s in \
            this position (the FC01 shape is pinned; substitution and \
            reordering are not supported by this route)"
           expected.Core.declared_name)
  | _ ->
      error_at expression.Core.span malformed_core
        (Printf.sprintf
           "FC01 intrinsic operand must be the visible parameter %s (the \
            FC01 shape is pinned; literals other than the stated-value forms \
            are not supported here)"
           expected.Core.declared_name)

let parameter_at validator index name typ =
  match List.nth_opt validator.Core.parameters index with
  | Some parameter
    when String.equal (key parameter.Core.declared_name) (key name)
         && parameter.Core.kind = Core.Parameter
         && same_type parameter.Core.typ typ -> Ok parameter
  | Some parameter ->
      error_at parameter.Core.span parameter_error
        (Printf.sprintf "FC01 parameter %S is not canonical %S"
           parameter.Core.declared_name name)
  | None ->
      error_at validator.Core.span parameter_error
        "FC01 validator requires exactly four parameters in canonical order"

let author_max_int span max_size =
  if Z.sign max_size < 0 then
    error_at span bound_error "FC01 Signers list bound must be non-negative"
  else if not (Z.fits_int max_size) then
    error_at span bound_error
      "FC01 Signers list bound is outside the supported integer range"
  else Ok (Z.to_int max_size)

let exact_parameters validator max_signatories =
  if List.length validator.Core.parameters <> 4 then
    error_at validator.Core.span parameter_error
      "FC01 validator requires exactly four parameters in canonical order"
  else
    let* signers =
      parameter_at validator 0 "TxSigners"
        (Core.List ({ Core.name = "Signers"; span = validator.Core.span },
                    Core.PaymentKeyHash, Z.of_int max_signatories))
    in
    let* beneficiary = parameter_at validator 1 "Beneficiary" Core.PaymentKeyHash in
    let* lower = parameter_at validator 2 "TxValidityLower" Core.PosixTime in
    let* deadline = parameter_at validator 3 "Deadline" Core.PosixTime in
    Ok (signers, beneficiary, lower, deadline)

let exact_type_declaration (contract : Core.contract) =
  match contract.Core.type_declarations with
  | [Core.List_declaration declaration]
    when String.equal (key declaration.Core.list_name) "signers"
         && declaration.Core.element_type = Core.PaymentKeyHash ->
      let* max_signatories =
        author_max_int declaration.Core.span declaration.Core.max_size
      in
      Ok (declaration.Core.list_name, max_signatories)
  | [Core.List_declaration declaration] ->
      error_at declaration.Core.span canonical_envelope
        "FC01 admits only TYPE Signers AS LIST OF PaymentKeyHash MAX n"
  | _ ->
      error_at contract.Core.span canonical_envelope
        "FC01 admits exactly one canonical Signers list type"

let exact_envelope (contract : Core.contract) =
  (* GEN-1: contract.name is not a compiler gate. Fc01Vesting remains the
     example spelling; OtherContract with the same Claim body must compile. *)
  if contract.Core.functions <> [] then
    error_at (List.hd contract.Core.functions).Core.span canonical_envelope
      "FC01 canonical envelope admits no FUNCTION declarations"
  else
    let* list_type_name, max_signatories = exact_type_declaration contract in
    match contract.Core.validators with
    | [validator] when String.equal (key validator.Core.name) "claim" ->
        if validator.Core.purpose <> Some Core.Spending then
          error_at validator.Core.span unsupported_validator
            "FC01 Claim validator must have SPENDING purpose"
        else Ok (list_type_name, max_signatories, validator)
    | [validator] ->
        error_at validator.Core.span canonical_envelope
          "FC01 validator must be exactly Claim"
    | _ ->
        error_at contract.Core.span canonical_envelope
          "FC01 canonical envelope requires exactly one Claim validator"

(* Beneficiary operand: either the canonical Beneficiary parameter name, or
   a source-stated 56-hex keyhash literal (which then must agree with the
   CLI specialization). *)
let beneficiary_operand beneficiary_parameter (expression : Core.expr) =
  match expression.Core.node with
  | Core.Name _ -> (
      match name_operand beneficiary_parameter expression with
      | Ok () -> Ok None
      | Error error -> Error error)
  | Core.Keyhash bytes -> Ok (Some (bytes, expression.Core.span))
  | _ ->
      error_at expression.Core.span malformed_core
        "FC01 signer operand must be the Beneficiary parameter or a \
         56-hex PaymentKeyHash literal"

(* Deadline operand: either the canonical Deadline parameter name, or a
   source-stated posix-ms integer literal (which then must agree with the
   CLI specialization). *)
let deadline_operand deadline_parameter (expression : Core.expr) =
  match expression.Core.node with
  | Core.Name _ -> (
      match name_operand deadline_parameter expression with
      | Ok () -> Ok None
      | Error error -> Error error)
  | Core.Time value -> Ok (Some (value, expression.Core.span))
  | _ ->
      error_at expression.Core.span malformed_core
        "FC01 deadline operand must be the Deadline parameter or an integer \
         literal (posix-ms)"

let exact_body contract validator parameters =
  let signers_parameter, beneficiary_parameter, lower_parameter, deadline_parameter =
    parameters
  in
  match validator.Core.body with
  | [ { Core.node = Core.Require signer; span = signer_span; _ };
      { Core.node = Core.Require validity; span = validity_span; _ };
      { Core.node = Core.Accept; span = accept; _ } ] ->
      let* source_beneficiary =
        match signer.Core.node with
        | Core.Signer_present { signers; signer } ->
            let* () = name_operand signers_parameter signers in
            beneficiary_operand beneficiary_parameter signer
        | _ ->
            error_at signer.Core.span malformed_core
              "FC01 first REQUIRE must be SIGNER_PRESENT(TxSigners, \
               Beneficiary) — or a 56-hex literal in the beneficiary \
               position (canonical order; reordering is not supported by \
               this route)"
      in
      let* source_deadline =
        match validity.Core.node with
        | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
            let* () = name_operand lower_parameter validity_lower in
            deadline_operand deadline_parameter deadline
        | _ ->
            error_at validity.Core.span malformed_core
              "FC01 second REQUIRE must be \
               VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline) — or \
               an integer posix-ms literal in the deadline position \
               (canonical order; reordering is not supported by this route)"
      in
      Ok
        ( { decoder = contract.Core.span; signer = signer_span;
            validity = validity_span; accept },
          { beneficiary = source_beneficiary; deadline = source_deadline } )
  | _ ->
      error_at validator.Core.span malformed_core
        "FC01 body must be exactly signer REQUIRE, then validity REQUIRE, \
         then ACCEPT (canonical order; reordering, adding, or removing \
         statements is not supported by this route)"

let specialize_error = "ABAS-A4H-FC01-SPECIALIZATION"

(* A source-stated specialization must FLOW into the compiled policy: the
   CLI flags have to state the same values. A mismatch is a loud located
   refusal at the source literal — never a silently-ignored source value
   (review item 4). *)
let enforce_specialization_agreement (policy : policy)
    (source_spec : source_specialization) =
  match source_spec.deadline with
  | Some (value, span) when not (Z.equal value policy.deadline) ->
      error_at span specialize_error
        (Printf.sprintf
           "FC01 source states deadline %s but the CLI specializes --deadline \
            %s; a stated source value must flow into the compiled policy — \
            pass the matching --deadline or remove the literal from the source"
           (Z.to_string value) (Z.to_string policy.deadline))
  | _ -> (
      match source_spec.beneficiary with
      | Some (bytes, span) when not (Bytes.equal bytes policy.beneficiary) ->
          error_at span specialize_error
            "FC01 source states a beneficiary keyhash that differs from the \
             CLI --beneficiary-hex; a stated source value must flow into the \
             compiled policy — pass the matching --beneficiary-hex or remove \
             the literal from the source"
      | _ -> Ok ())

let configured_policy (span : Syntax.span) (policy : policy) =
  if Bytes.length policy.beneficiary = 0 then
    error_at span parameter_error "FC01 beneficiary policy identity must not be empty"
  else if Z.sign policy.deadline < 0 || not (Z.fits_int policy.deadline) then
    error_at span parameter_error
      "FC01 deadline must be a bounded non-negative supported integer"
  else Ok ()

let checked_plan ~filename ~source contract policy =
  let* list_type_name, max_signatories, validator = exact_envelope contract in
  let* parameters = exact_parameters validator max_signatories in
  let* sites, source_spec = exact_body contract validator parameters in
  let* () = configured_policy validator.Core.span policy in
  let* () = enforce_specialization_agreement policy source_spec in
  Ok { contract; validator; list_type_name; max_signatories; policy;
       source_specialization = source_spec; sites; filename; source }

let fragment_site name span : Fragment.site =
  { stable_name = name; loc = Runtime.backend_loc span }

let fragment_result span result =
  Result.map_error
    (fun e ->
      { Syntax.code = backend_failure; span;
        message = Fragment.error_code e ^ ": " ^ Fragment.error_message e })
    result

let lower plan =
  let* scope = fragment_result plan.validator.Core.span
    (Fragment.make_scope "adabasic-a4h-fc01") in
  let* success = fragment_result plan.sites.accept
    (Fragment.unit_success ~scope
       ~site:(fragment_site "fc01-accept" plan.sites.accept)) in
  let* fragment = fragment_result plan.sites.decoder
    (Fragment.with_decoded_context ~purpose:Fragment.Guard_spending ~scope ~context_var:"ctx"
       ~decoder_use_site:(fragment_site "fc01-decoder" plan.sites.decoder)
       ~stable_projection_site:None
       ~reject:"AdaBasic FC01 malformed ScriptContext"
       ~body:(fun context ->
         let* valid = Fragment.validity_starts_at_or_after_in_context ~context
           ~deadline:(Z.to_int plan.policy.deadline)
           ~site:(fragment_site "fc01-validity" plan.sites.validity)
           ~reject:"AdaBasic FC01 validity REQUIRE failed" ~success in
         Fragment.signer_present_in_context
           ~max_signatories:plan.max_signatories ~context
           ~pkh:plan.policy.beneficiary
           ~site:(fragment_site "fc01-signer" plan.sites.signer)
           ~reject:"AdaBasic FC01 signer REQUIRE failed" ~success:valid ())) in
  Ok (Builder.program ~name:"Fc01Vesting-fc01" ~params:["ctx"]
        ~body:(Basic_spent_ref.guard ~context_var:"ctx" (Fragment.term fragment)) (), fragment)

let backend_input plan program locs =
  { Input.program; source_files = [{ path = plan.filename; content = Some plan.source }];
    field_strategy = Input.No_fields; language_id = "adabasic";
    language_version = "a4h-fc01-live";
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = Some locs }

let backend_config () =
  let c = Config.default () in
  { c with language_id = "adabasic"; language_version = "a4h-fc01-live";
    compiler_version = "adabasic-a4h-fc01-live";
    deterministic_seed = "adabasic-a4h-fc01-live";
    emit_source_map = true; residual_mode = Some Artifacts.Residual }

let compile_plan ?requested_optimization plan =
  let* program, fragment = lower plan in
  let* explicit = fragment_result plan.validator.Core.span
    (Fragment.to_source_map_locs ~output_file:(plan.filename ^ ".uplc") fragment) in
  let program, locs =
    Runtime.Cps_spans.attach_program
      ~program_loc:(Runtime.Cps_spans.loc_of_span plan.validator.Core.span)
      ~explicit ~filename:plan.filename ~source:plan.source program
  in
  let outcome = Compile.compile_from_cps ?requested_optimization (backend_config ())
    (backend_input plan program locs) in
  match outcome.Compile.artifacts with
  | Some artifacts ->
      Ok { plan; artifacts; cps_text = Cabol_cps.Cps_pp.program_to_string program;
           locs }
  | None ->
      let detail = String.concat "\n"
        (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics) in
      error_at plan.validator.Core.span backend_failure
        (if detail = "" then "FC01 backend produced no artifact"
         else "FC01 backend produced no artifact: " ^ detail)

let compile_source_with ~requested_optimization ~filename ~source ~beneficiary ~deadline =
  let span = fallback_span filename in
  safe span (fun () ->
    let* contract = Basic_check.check_source ~filename source in
    let* plan = checked_plan ~filename ~source contract
      { beneficiary = Bytes.copy beneficiary; deadline } in
    compile_plan ?requested_optimization plan)

let compile_source ~filename ~source ~beneficiary ~deadline =
  compile_source_with ~requested_optimization:None ~filename ~source ~beneficiary ~deadline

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

let policy_identity plan =
  let digest bytes = Digest.to_hex (Digest.string (Bytes.to_string bytes)) in
  Digest.to_hex
    (Digest.string
       (String.concat "|"
          [ "a4h-fc01-live"; plan.filename; plan.source; plan.contract.Core.name;
            plan.validator.Core.name;
            (match plan.validator.Core.purpose with
            | Some purpose -> Core.purpose_name purpose
            | None -> "NONE");
            plan.list_type_name;
            "max-signatories=" ^ string_of_int plan.max_signatories;
            "decoder=" ^ span_key plan.sites.decoder;
            "signer=" ^ span_key plan.sites.signer;
            "validity=" ^ span_key plan.sites.validity;
            "accept=" ^ span_key plan.sites.accept;
            "beneficiary=" ^ digest plan.policy.beneficiary;
            "deadline=" ^ Z.to_string plan.policy.deadline ]))

let artifact_evidence compiled =
  let artifacts = compiled.artifacts in
  let compact = Option.value ~default:artifacts.uplc_text artifacts.uplc_compact_text in
  let semantic_sites =
    [ { name = "fc01-decoder"; span = compiled.plan.sites.decoder };
      { name = "fc01-signer"; span = compiled.plan.sites.signer };
      { name = "fc01-validity"; span = compiled.plan.sites.validity };
      { name = "fc01-accept"; span = compiled.plan.sites.accept } ]
  in
  let generated_names, generated_locations =
    Basic_source_map_evidence.project ~source_map:artifacts.source_map_v3
      ~use_site_names:compiled.locs.use_site_names ~loc_map:compiled.locs.loc_map
  in
  let generated_locations =
    List.map (fun (name, loc) -> { name; span = span_of_backend_loc loc })
      generated_locations
  in
  let generated_use_names = compiled.locs.use_site_names in
  let generated_use_locations =
    List.map
      (fun (name, loc) -> { name; span = span_of_backend_loc loc })
      compiled.locs.use_locs
  in
  { validator_name = compiled.plan.validator.Core.name; purpose = "Spending";
    residual_mode = "Residual"; runtime_parameters = ["ctx"];
    configured_parameters = ["Beneficiary"; "Deadline"];
    list_type_name = compiled.plan.list_type_name;
    max_signatories = compiled.plan.max_signatories;
    semantic_sites; unemitted_sites = []; generated_names; generated_locations;
    generated_use_names; generated_use_locations;
    policy_identity = policy_identity compiled.plan;
    source_filename = compiled.plan.filename; source_content = compiled.plan.source;
    fingerprint = artifacts.build_fingerprint; cps_text = compiled.cps_text;
    uplc_text = artifacts.uplc_text; compact_uplc_text = compact;
    source_map = artifacts.source_map_v3;
    sizes = {
      pretty_uplc_bytes = String.length artifacts.uplc_text;
      compact_uplc_bytes = availability_of_option String.length artifacts.uplc_compact_text;
      source_map_bytes = availability_of_option String.length artifacts.source_map_v3;
      flat_uplc_bytes = Unavailable "flat measurement is emitted on request";
      double_cbor_bytes = Unavailable "flat measurement is emitted on request" } }

let evaluate_data compiled data =
  safe compiled.plan.validator.Core.span (fun () ->
    Ok (Eval_reference.evaluate_validator_with_data compiled.artifacts data))

let output_artifacts ?(emit_flat = false) compiled =
  match compiled.artifacts.uplc_compact_text, compiled.artifacts.source_map_v3 with
  | None, _ -> Error "backend did not emit compact UPLC"
  | _, None -> Error "backend did not emit a V3 source map"
  | Some _, Some source_map when source_map = "" ->
      Error "backend emitted an empty V3 source map"
  | Some compact_uplc, Some source_map ->
      let finish flat double_cbor_hex =
        Ok { pretty_uplc = compiled.artifacts.uplc_text; compact_uplc; source_map;
             flat; double_cbor_hex; build_fingerprint = compiled.artifacts.build_fingerprint;
             policy_identity = policy_identity compiled.plan;
             validator_name = compiled.plan.validator.Core.name;
             residual_stamp = Artifacts.cli_stamp_of_option compiled.artifacts.residual_mode }
      in
      if not emit_flat then finish None None
      else
        match Basic_pluc_measurement.flat_measure compiled.artifacts.uplc_text with
        | Error reason -> Error reason
        | Ok flat ->
            finish (Some flat) (Some (Cabol_common.Cip57.double_cbor_wrap_hex flat))

let measure_data compiled data =
  safe compiled.plan.validator.Core.span (fun () ->
    let evidence = artifact_evidence compiled in
    let outcome = Eval_reference.evaluate_validator_with_data compiled.artifacts data in
    let runtime_verdict =
      match outcome with
      | Eval_reference.Success (Eval_reference.VConst Cabol_uplc.Uplc_ast.Unit) ->
          Unit_success
      | Eval_reference.Success _ ->
          Unsupported "reference evaluator returned non-unit success"
      | Eval_reference.Failure message -> Real_failure message
      | Eval_reference.Unsupported message -> Unsupported message
    in
    let flat_uplc_bytes, double_cbor_bytes =
      match Basic_pluc_measurement.flat_measure compiled.artifacts.uplc_text with
      | Error reason -> Unavailable reason, Unavailable reason
      | Ok bytes ->
          let wrapped = Cabol_common.Cip57.double_cbor_wrap_hex bytes in
          Available (Bytes.length bytes), Available (String.length wrapped / 2)
    in
    let sizes = { evidence.sizes with flat_uplc_bytes; double_cbor_bytes } in
    let execution_cost =
      match runtime_verdict with
      | Unit_success ->
          (match Basic_pluc_measurement.cost_measure compiled.artifacts.uplc_text data with
           | Basic_pluc_measurement.Measured { cpu; memory } -> Measured { cpu; memory }
           | Basic_pluc_measurement.Cost_unavailable reason ->
               Cost_unavailable reason)
      | Real_failure _ -> Cost_unavailable "accepting cost only; runtime was Failure"
      | Unsupported _ -> Cost_unavailable "accepting cost only; runtime was Unsupported"
    in
    Ok { evidence; runtime_verdict; execution_cost; sizes })

let compile_outcome compiled =
  { Compile.artifacts = Some compiled.artifacts; diagnostics = [] }

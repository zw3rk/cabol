(** A4g-S4 — normal checked-Core FC03 residual route.

    The source is checked first and the lowering recognizes only the exact
    checked 2-of-3 Boolean DNF.  The runtime count walk is the enrolled
    [Enrolled_sc_fragment.bounded_authorized_signer_count_at_least] bound. *)

module Core = Basic_core
module Fragment = Cabol_backend.Residual_sc_fragment
module Enrolled = Cabol_backend.Enrolled_sc_fragment
module Builder = Cabol_backend.Cps_builder
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Eval_reference = Cabol_backend.Eval_reference
module Common_ast = Cabol_common.Ast
module U = Cabol_uplc.Uplc_ast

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

type evidence = {
  validator_name : string;
  purpose : string;
  residual_mode : string;
  runtime_parameters : string list;
  configured_parameters : string list;
  threshold : int;
  max_signatories : int;
  semantic_sites : site list;
  unemitted_sites : site list;
  generated_names : string list;
  generated_locations : site list;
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

type policy = { signer_a : bytes; signer_b : bytes; signer_c : bytes }
type sites = {
  require : Syntax.span;
  accept : Syntax.span;
}
type plan = {
  contract : Core.contract;
  validator : Core.validator;
  parameters : Core.binding list;
  policy : policy;
  sites : sites;
  filename : string;
  source : string;
}
type compiled = {
  plan : plan;
  artifacts : Artifacts.t;
  cps_text : string;
  locs : Input.source_map_locs;
}
type evaluation = Eval_reference.t
type measured_cost = { cpu : int; memory : int }
type execution_cost = Measured of measured_cost | Cost_unavailable of string
type runtime_verdict =
  | Unit_success
  | Real_failure of string
  | Unsupported of string
type measurement = {
  evidence : evidence;
  runtime_verdict : runtime_verdict;
  execution_cost : execution_cost;
  sizes : sizes;
}

let parameter_error = "ABAS-A4G-FC03-PARAMETERS"
let malformed_core = "ABAS-A4G-FC03-CORE"
let canonical_envelope = "ABAS-A4G-FC03-ENVELOPE"
let unsupported_validator = "ABAS-A4G-FC03-VALIDATOR"
let backend_failure = "ABAS-A4G-FC03-BACKEND"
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
        (Printf.sprintf "A4g FC03 backend exception: %s" (Printexc.to_string exn))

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

let expected_parameter validator index name =
  match List.nth_opt validator.Core.parameters index with
  | Some parameter
    when String.equal (key parameter.declared_name) (key name)
         && parameter.kind = Core.Parameter
         && parameter.typ = Core.PaymentKeyHash ->
      Ok parameter
  | Some parameter ->
      error_at parameter.span parameter_error
        (Printf.sprintf "FC03 parameter %S is not canonical %S"
           parameter.declared_name name)
  | None ->
      error_at validator.span parameter_error
        "FC03 validator parameter arity is not canonical"

let exact_parameters validator =
  if List.length validator.Core.parameters <> 3 then
    error_at validator.span parameter_error
      "FC03 validator requires exactly SignerA, SignerB, SignerC"
  else
    let* a = expected_parameter validator 0 "SignerA" in
    let* b = expected_parameter validator 1 "SignerB" in
    let* c = expected_parameter validator 2 "SignerC" in
    Ok [a; b; c]

let exact_validator (contract : Core.contract) =
  (* GEN-1: contract.name is not a compiler gate. MultisigThreshold remains
     the example spelling; OtherContract with the same Authorize body must
     compile. *)
  if contract.type_declarations <> [] || contract.functions <> [] then
    error_at contract.span canonical_envelope
      "FC03 canonical envelope admits no TYPE or FUNCTION declarations"
  else
    match contract.validators with
    | [validator]
      when String.equal (key validator.name) "authorize" ->
        if validator.purpose <> Some Core.Spending then
          error_at validator.span unsupported_validator
            "FC03 Authorize validator must have SPENDING purpose"
        else Ok validator
    | [validator] ->
        error_at validator.span canonical_envelope
          "FC03 validator must be exactly Authorize"
    | _ ->
        error_at contract.span canonical_envelope
          "FC03 canonical envelope requires exactly one validator"

let name_is (expression : Core.expr) (binding : Core.binding) =
  match expression.Core.node with
  | Core.Name actual when same_binding actual binding -> Ok ()
  | Core.Name _ ->
      error_at expression.span malformed_core
        "FC03 intrinsic operand binding is not canonical"
  | _ ->
      error_at expression.span malformed_core
        "FC03 intrinsic operand must be a visible parameter name"

(* 2026-08-22 adversarial review item 5: near-miss refusals must NAME the
   canonical shape boundary, so a user whose (semantically equivalent)
   reordered DNF is refused understands it is the pinned order — not their
   parameter bindings — that the route does not support. *)
let dnf_order_message =
  "FC03 canonical form requires the DNF order \
   (A AND B) OR (A AND C) OR (B AND C) with A=SignerA B=SignerB C=SignerC \
   — reordering, regrouping, or swapping AND operands is not supported by \
   this route"

let leaf (expression : Core.expr) (binding : Core.binding) =
  let rec strip (expression : Core.expr) =
    match expression.Core.node with
    | Core.Parenthesized inner -> strip inner
    | _ -> expression
  in
  match (strip expression).Core.node with
  | Core.Transaction_signed_by { signer } -> (
      match name_is signer binding with
      | Ok () -> Ok ()
      | Error _ ->
          error_at expression.span malformed_core
            (Printf.sprintf
               "FC03 DNF position mismatch: this leaf must be \
                TRANSACTION_SIGNED_BY(%s); %s" binding.Core.declared_name
               dnf_order_message))
  | _ ->
      error_at expression.span malformed_core
        "FC03 DNF leaf must be TRANSACTION_SIGNED_BY(parameter)"

let pair (expression : Core.expr) left_binding right_binding =
  let rec strip (expression : Core.expr) =
    match expression.Core.node with
    | Core.Parenthesized inner -> strip inner
    | _ -> expression
  in
  match (strip expression).Core.node with
  | Core.Binary (Core.And, left, right) ->
      let* () = leaf left left_binding in
      leaf right right_binding
  | _ ->
      error_at expression.span malformed_core
        (Printf.sprintf
           "FC03 DNF pair must be an AND of exactly two signer leaves, \
            (%s AND %s) in that operand order; %s"
           left_binding.Core.declared_name right_binding.Core.declared_name
           dnf_order_message)

let exact_dnf (validator : Core.validator) parameters =
  match parameters with
  | [a; b; c] ->
      (match validator.Core.body with
       | [{ Core.node = Core.Require expression; span = require; _ };
          { Core.node = Core.Accept; span = accept; _ }] ->
           let rec strip (expression : Core.expr) =
             match expression.Core.node with
             | Core.Parenthesized inner -> strip inner
             | _ -> expression
           in
           (match (strip expression).Core.node with
            | Core.Binary (Core.Or, left, right) ->
                (match (strip left).Core.node with
                 | Core.Binary (Core.Or, ab, ac) ->
                     let* () = pair ab a b in
                     let* () = pair ac a c in
                     let* () = pair right b c in
                     Ok { require; accept }
                 | _ -> error_at expression.span malformed_core dnf_order_message)
            | _ ->
                error_at expression.span malformed_core
                  ("FC03 REQUIRE must be the canonical AB OR AC OR BC DNF; "
                   ^ dnf_order_message))
       | _ ->
           error_at validator.span malformed_core
             "FC03 body must be exactly one REQUIRE followed by ACCEPT \
              (canonical shape; anything else is not supported by this route)")
  | _ -> error_at validator.span parameter_error "FC03 parameters are incomplete"

let configured_parameters (parameters : Core.binding list) (policy : policy) =
  let check_nonempty (parameter : Core.binding) bytes label =
    if Bytes.length bytes = 0 then
      error_at parameter.span parameter_error
        (Printf.sprintf "%s policy identity must not be empty" label)
    else Ok ()
  in
  match parameters with
  | [a; b; c] ->
      let* () = check_nonempty a policy.signer_a "SignerA" in
      let* () = check_nonempty b policy.signer_b "SignerB" in
      let* () = check_nonempty c policy.signer_c "SignerC" in
      if Bytes.equal policy.signer_a policy.signer_b then
        error_at b.span parameter_error "SignerB duplicates SignerA policy identity"
      else if Bytes.equal policy.signer_a policy.signer_c then
        error_at c.span parameter_error "SignerC duplicates SignerA policy identity"
      else if Bytes.equal policy.signer_b policy.signer_c then
        error_at c.span parameter_error "SignerC duplicates SignerB policy identity"
      else Ok ()
  | parameter :: _ ->
      error_at parameter.span parameter_error "FC03 parameters are incomplete"
  | [] ->
      (* DEF-I-04: no parameter binding to borrow a span from. The old
         catch-all called List.hd here and raised Failure "hd" when the
         validator declared no parameters at all. *)
      error_at (fallback_span "") parameter_error
        "FC03 parameters are incomplete"

let checked_plan ~filename ~source contract policy =
  let* validator = exact_validator contract in
  let* parameters = exact_parameters validator in
  let* sites = exact_dnf validator parameters in
  let* () = configured_parameters parameters policy in
  Ok { contract; validator; parameters; policy; sites; filename; source }

let fragment_site name span : Fragment.site =
  { stable_name = name;
    loc = Basic_signer_runtime.backend_loc span }

let fragment_result span result =
  Result.map_error
    (fun e ->
      { Syntax.code = backend_failure; span;
        message = Fragment.error_code e ^ ": " ^ Fragment.error_message e })
    result

let lower plan =
  let* scope = fragment_result plan.validator.span
    (Fragment.make_scope "adabasic-a4g-fc03") in
  let* success = fragment_result plan.sites.accept
    (Fragment.unit_success ~scope ~site:(fragment_site "fc03-accept" plan.sites.accept)) in
  let* fragment = fragment_result plan.sites.require
    (Enrolled.bounded_authorized_signer_count_at_least ~bounds:Enrolled.bounds
       ~scope ~context_var:"ctx"
       ~authorized:[plan.policy.signer_a; plan.policy.signer_b; plan.policy.signer_c]
       ~threshold:2
       ~loop_site:(fragment_site "fc03-loop" plan.sites.require)
       ~membership_site:(fragment_site "fc03-membership" plan.sites.require)
       ~sum_site:(fragment_site "fc03-sum" plan.sites.require)
       ~threshold_site:(fragment_site "fc03-threshold" plan.sites.require)
       ~overflow_site:(fragment_site "fc03-overflow" plan.sites.require)
       ~reject:"AdaBasic FC03 threshold REQUIRE failed"
       ~overflow_reject:"AdaBasic FC03 signatory bound exceeded" ~success) in
  Ok (Builder.program ~name:"MultisigThreshold-fc03" ~params:["ctx"]
        ~body:(Basic_spent_ref.guard ~context_var:"ctx" (Fragment.term fragment)) (), fragment)

let backend_input plan program locs =
  { Input.program; source_files = [{ path = plan.filename; content = Some plan.source }];
    field_strategy = Input.No_fields; language_id = "adabasic";
    language_version = "a4g-fc03-s4";
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = Some locs }

let backend_config () =
  let c = Config.default () in
  { c with language_id = "adabasic"; language_version = "a4g-fc03-s4";
    compiler_version = "adabasic-a4g-fc03-s4";
    deterministic_seed = "adabasic-a4g-fc03-s4";
    emit_source_map = true; residual_mode = Some Artifacts.Residual }

let compile_plan ?requested_optimization plan =
  let* program, fragment = lower plan in
  let* explicit = fragment_result plan.validator.span
    (Fragment.to_source_map_locs ~output_file:(plan.filename ^ ".uplc") fragment) in
  let program, locs =
    Basic_signer_runtime.Cps_spans.attach_program
      ~program_loc:
        (Basic_signer_runtime.Cps_spans.loc_of_span plan.validator.span)
      ~explicit ~filename:plan.filename ~source:plan.source program
  in
  let outcome = Compile.compile_from_cps ?requested_optimization (backend_config ())
    (backend_input plan program locs) in
  match outcome.artifacts with
  | Some artifacts ->
      Ok { plan; artifacts; cps_text = Cabol_cps.Cps_pp.program_to_string program; locs }
  | None ->
      let detail = String.concat "\n"
        (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics) in
      error_at plan.validator.span backend_failure
        (if detail = "" then "FC03 backend produced no artifact"
         else "FC03 backend produced no artifact: " ^ detail)

let compile_source_with ~requested_optimization ~filename ~source ~signer_a ~signer_b ~signer_c =
  let span = fallback_span filename in
  safe span (fun () ->
    let* contract = Basic_check.check_source ~filename source in
    let* plan = checked_plan ~filename ~source contract
      { signer_a = Bytes.copy signer_a; signer_b = Bytes.copy signer_b;
        signer_c = Bytes.copy signer_c } in
    compile_plan ?requested_optimization plan)

let compile_source ~filename ~source ~signer_a ~signer_b ~signer_c =
  compile_source_with ~requested_optimization:None ~filename ~source ~signer_a ~signer_b ~signer_c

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
  let parameters =
    List.map
      (fun (parameter : Core.binding) ->
        String.concat ":"
          [parameter.declared_name; Core.typ_name parameter.typ; span_key parameter.span])
      plan.parameters
  in
  let sites =
    [ "require=" ^ span_key plan.sites.require;
      "accept=" ^ span_key plan.sites.accept ]
  in
  let digest bytes = Digest.to_hex (Digest.string (Bytes.to_string bytes)) in
  Digest.to_hex
    (Digest.string
       (String.concat "|"
          (["fc03-s4"; plan.filename; plan.source; plan.contract.name;
            (match plan.validator.purpose with
            | Some purpose -> Core.purpose_name purpose
            | None -> "NONE");
            plan.validator.name;
            "threshold=2"; "max-signatories=none"]
           @ parameters @ sites
           @ ["SignerA=" ^ digest plan.policy.signer_a;
              "SignerB=" ^ digest plan.policy.signer_b;
              "SignerC=" ^ digest plan.policy.signer_c])))

let semantic_sites plan =
  [ { name = "fc03-loop"; span = plan.sites.require };
    { name = "fc03-membership"; span = plan.sites.require };
    { name = "fc03-sum"; span = plan.sites.require };
    { name = "fc03-threshold"; span = plan.sites.require };
    { name = "fc03-overflow"; span = plan.sites.require };
    { name = "fc03-accept"; span = plan.sites.accept } ]

let artifact_evidence compiled =
  let artifacts = compiled.artifacts in
  let compact = Option.value ~default:artifacts.uplc_text artifacts.uplc_compact_text in
  let semantic_sites = semantic_sites compiled.plan in
  let generated_names, generated_locations =
    Basic_source_map_evidence.project ~source_map:artifacts.source_map_v3
      ~use_site_names:compiled.locs.use_site_names ~loc_map:compiled.locs.loc_map
  in
  let generated_locations =
    List.map
      (fun (name, loc) -> { name; span = span_of_backend_loc loc })
      generated_locations
  in
  { validator_name = compiled.plan.validator.name; purpose = "Spending";
    residual_mode = "Residual"; runtime_parameters = ["ctx"];
    configured_parameters = ["SignerA"; "SignerB"; "SignerC"];
    (* No signatory-list maximum. The field stays on the evidence record. *)
    threshold = 2; max_signatories = 0;
    semantic_sites; unemitted_sites = [];
    generated_names; generated_locations; policy_identity = policy_identity compiled.plan;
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
  safe compiled.plan.validator.span (fun () ->
    Ok (Eval_reference.evaluate_validator_with_data compiled.artifacts data))

let output_artifacts ?(emit_flat = false) compiled =
  match compiled.artifacts.uplc_compact_text, compiled.artifacts.source_map_v3 with
  | None, _ -> Error "backend did not emit compact UPLC"
  | _, None -> Error "backend did not emit a V3 source map"
  | Some _compact_uplc, Some source_map when source_map = "" ->
      Error "backend emitted an empty V3 source map"
  | Some compact_uplc, Some source_map ->
      let finish flat double_cbor_hex =
        Ok { pretty_uplc = compiled.artifacts.uplc_text; compact_uplc; source_map;
             flat; double_cbor_hex; build_fingerprint = compiled.artifacts.build_fingerprint;
             policy_identity = policy_identity compiled.plan;
             validator_name = compiled.plan.validator.name;
             residual_stamp = Artifacts.cli_stamp_of_option compiled.artifacts.residual_mode }
      in
      if not emit_flat then finish None None
      else
        match Basic_pluc_measurement.flat_measure compiled.artifacts.uplc_text with
        | Error reason -> Error reason
        | Ok flat ->
            finish (Some flat) (Some (Cabol_common.Cip57.double_cbor_wrap_hex flat))

let measure_data compiled data =
  safe compiled.plan.validator.span (fun () ->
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

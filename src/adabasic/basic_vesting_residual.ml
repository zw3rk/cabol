(** A4f canonical FC01 fixture residual.

    This is deliberately a narrow library seam.  It accepts ordinary located
    source, checks the exact four-parameter vesting wedge, and embeds the
    supplied signer/time fixtures in a CPS program.  [ctx] remains an ignored
    backend parameter: this is not live ScriptContext decoding. *)

module Core = Basic_core
module Eval = Basic_eval
module Cps = Cabol_cps.Cps_ast
module Builder = Cabol_backend.Cps_builder
module Backend_input = Cabol_backend.Backend_input
module Backend_config = Cabol_backend.Backend_config
module Backend_artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Eval_reference = Cabol_backend.Eval_reference
module Runtime = Basic_signer_runtime

type error = Syntax.error

type prepared = {
  contract : Core.contract;
  validator : Core.validator;
  source_filename : string;
  source_content : string;
  list_type_name : string;
  declared_max : Z.t;
  signer_bytes : string list;
  beneficiary_bytes : string;
  validity_lower : Z.t;
  deadline : Z.t;
}

type lowering = {
  program : Cps.program;
  source_map_locs : Backend_input.source_map_locs;
}

type compiled = {
  prepared : prepared;
  lowering : lowering;
  input : Backend_input.t;
  config : Backend_config.t;
  outcome : Compile.compile_outcome;
}

let unknown_validator = "ABAS-A4F-E001"
let unsupported_purpose = "ABAS-A4F-E002"
let fixture_arity = "ABAS-A4F-E003"
let fixture_nominal_mismatch = "ABAS-A4F-E004"
let residual_bound_exceeded = "ABAS-A4F-E005"
let unsupported_core_expression = "ABAS-A4F-E006"
let unsupported_core_statement = "ABAS-A4F-E007"
let malformed_core = "ABAS-A4F-E008"
let fixture_missing_signer_present = "ABAS-A4F-E009"
let fixture_missing_validity = "ABAS-A4F-E010"
let backend_failure = "ABAS-A4F-E011"
let fixture_time_range = "ABAS-A4F-E012"

let validity_starts_at_or_after_arity =
  Basic_check.validity_starts_at_or_after_arity
let validity_starts_at_or_after_lower_type =
  Basic_check.validity_starts_at_or_after_lower_type
let validity_starts_at_or_after_deadline_type =
  Basic_check.validity_starts_at_or_after_deadline_type
let validity_starts_at_or_after_function_collision =
  Basic_check.validity_starts_at_or_after_function_collision

let error_to_string = Syntax.error_to_string

let error_at span code message : ('a, error) result =
  Error { Syntax.code; message; span }

let key value = String.lowercase_ascii value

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

let core_purpose = function
  | Core.Spending -> Ok Cabol_kernel.Script_context.Spending
  | Core.Minting -> Ok Cabol_kernel.Script_context.Minting
  | Core.Certifying -> Ok Cabol_kernel.Script_context.Certifying
  | Core.Rewarding -> Ok Cabol_kernel.Script_context.Rewarding
  | Core.Voting -> Ok Cabol_kernel.Script_context.Voting
  | Core.Proposing -> Ok Cabol_kernel.Script_context.Proposing

let find_validator ?validator (contract : Core.contract) =
  match validator with
  | Some name ->
      List.find_opt
        (fun (candidate : Core.validator) ->
          String.equal (key candidate.Core.name) (key name))
        contract.Core.validators
  | None ->
      (match contract.Core.validators with
       | [ candidate ] -> Some candidate
       | _ -> None)

let list_declaration (contract : Core.contract) name =
  List.find_opt
    (function
      | Core.List_declaration declaration ->
          String.equal (key declaration.Core.list_name) (key name)
      | Core.Enum_declaration _ | Core.Record_declaration _ -> false)
    contract.Core.type_declarations
  |> Option.map (function
       | Core.List_declaration declaration -> declaration
       | Core.Enum_declaration _ | Core.Record_declaration _ ->
           assert false)

let name_operand (expression : Core.expr) expected_binding =
  match expression.Core.node with
  | Core.Name binding when same_binding binding expected_binding -> Ok ()
  | Core.Name _ ->
      error_at expression.Core.span fixture_nominal_mismatch
        "intrinsic operand binding is not the corresponding visible parameter"
  | _ ->
      error_at expression.Core.span unsupported_core_expression
        "A4f intrinsic operands must be visible parameter names"

let parameter_at validator index expected_name expected_type =
  match List.nth_opt validator.Core.parameters index with
  | None ->
      error_at validator.Core.span fixture_arity
        "FC01 requires exactly four parameters in canonical order"
  | Some (parameter : Core.binding) when
      not (String.equal (key parameter.Core.declared_name) (key expected_name)) ->
      error_at parameter.Core.span fixture_nominal_mismatch
        (Printf.sprintf "parameter %S is not the canonical FC01 parameter %S"
           parameter.Core.declared_name expected_name)
  | Some parameter when parameter.Core.kind <> Core.Parameter ->
      error_at parameter.Core.span malformed_core
        "FC01 parameter has the wrong binding kind"
  | Some parameter when not (same_type parameter.Core.typ expected_type) ->
      error_at parameter.Core.span fixture_nominal_mismatch
        (Printf.sprintf "parameter %S has the wrong nominal type"
           parameter.Core.declared_name)
  | Some parameter -> Ok parameter

let exact_parameters validator =
  if List.length validator.Core.parameters <> 4 then
    error_at validator.Core.span fixture_arity
      "FC01 requires exactly four parameters in canonical order"
  else
    match
      parameter_at validator 0 "TxSigners"
        (Core.List
           ({ Core.name = "Signers"; span = validator.Core.span },
            Core.PaymentKeyHash, Z.of_int 8)),
      parameter_at validator 1 "Beneficiary" Core.PaymentKeyHash,
      parameter_at validator 2 "TxValidityLower" Core.PosixTime,
      parameter_at validator 3 "Deadline" Core.PosixTime
    with
    | Error error, _, _, _ | _, Error error, _, _ | _, _, Error error, _
    | _, _, _, Error error -> Error error
    | Ok signers, Ok beneficiary, Ok lower, Ok deadline ->
        Ok (signers, beneficiary, lower, deadline)

let validate_list_type contract expression =
  match expression.Core.typ with
  | Core.List (reference, Core.PaymentKeyHash, max_size) ->
      (match list_declaration contract reference.Core.name with
       | None ->
           error_at expression.Core.span fixture_nominal_mismatch
             "FC01 signer list has no matching nominal declaration"
       | Some declaration when
           declaration.Core.element_type <> Core.PaymentKeyHash
           || not (Z.equal declaration.Core.max_size max_size) ->
           error_at expression.Core.span fixture_nominal_mismatch
             "FC01 signer list declaration metadata is inconsistent"
       | Some _ when Z.sign max_size < 0 || Z.gt max_size (Z.of_int 8) ->
           error_at expression.Core.span residual_bound_exceeded
             "A4f residual list bound is limited to 8"
       | Some declaration -> Ok (declaration.Core.list_name, max_size))
  | Core.List _ ->
      error_at expression.Core.span fixture_nominal_mismatch
        "FC01 signer list must contain PaymentKeyHash elements"
  | _ ->
      error_at expression.Core.span fixture_nominal_mismatch
        "FC01 TxSigners must be a declared bounded Signers list"

let validate_body contract validator parameters =
  let signers_parameter, beneficiary_parameter, lower_parameter,
      deadline_parameter = parameters
  in
  match validator.Core.body with
  | [ { Core.node = Core.Require signer_test; _ };
      { Core.node = Core.Require validity_test; _ };
      { Core.node = Core.Accept; _ } ] ->
      let signer_ok =
        match signer_test.Core.node with
        | Core.Signer_present { signers; signer } ->
            (match name_operand signers signers_parameter with
             | Error error -> Error error
             | Ok () ->
                 (match name_operand signer beneficiary_parameter with
                  | Error error -> Error error
                  | Ok () -> validate_list_type contract signers))
        | Core.Validity_starts_at_or_after _ ->
            error_at signer_test.Core.span fixture_missing_signer_present
              "FC01 first REQUIRE must be SIGNER_PRESENT"
        | _ ->
            error_at signer_test.Core.span fixture_missing_signer_present
              "FC01 first REQUIRE must be SIGNER_PRESENT"
      in
      (match signer_ok with
       | Error error -> Error error
       | Ok (list_type_name, declared_max) ->
           (match validity_test.Core.node with
            | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
                (match name_operand validity_lower lower_parameter with
                 | Error error -> Error error
                 | Ok () ->
                     (match name_operand deadline deadline_parameter with
                      | Error error -> Error error
                      | Ok () -> Ok (list_type_name, declared_max)))
            | Core.Signer_present _ ->
                error_at validity_test.Core.span fixture_missing_validity
                  "FC01 second REQUIRE must be VALIDITY_STARTS_AT_OR_AFTER"
            | _ ->
                error_at validity_test.Core.span fixture_missing_validity
                  "FC01 second REQUIRE must be VALIDITY_STARTS_AT_OR_AFTER"))
  | [] ->
      error_at validator.Core.span malformed_core
        "FC01 validator body falls through without its terminal ACCEPT"
  | _ ->
      error_at validator.Core.span unsupported_core_statement
        "FC01 body must be exactly two REQUIRE statements followed by ACCEPT"

let collect_signers span = function
  | Eval.List { type_name; elements; max_size } ->
      Ok (type_name, elements, max_size)
  | _ ->
      error_at span fixture_nominal_mismatch
        "FC01 fixture must begin with a nominal Signers list"

let prepare_core ?validator ~filename ~source (contract : Core.contract)
    (arguments : Eval.value list) =
  match find_validator ?validator contract with
  | None ->
      error_at contract.Core.span unknown_validator
        "selected validator is unknown or validator selection is ambiguous"
  | Some validator ->
      (match core_purpose validator.Core.purpose with
       | Error error -> Error error
       | Ok Cabol_kernel.Script_context.Spending ->
           if contract.Core.functions <> [] then
             error_at (List.hd contract.Core.functions).Core.span
               unsupported_core_statement
               "FUNCTION declarations are outside the A4f fixture wedge"
           else
             (match exact_parameters validator with
              | Error error -> Error error
              | Ok parameters ->
                  (match validate_body contract validator parameters with
                   | Error error -> Error error
                   | Ok (list_type_name, declared_max) ->
                       (match arguments with
                        | [ list_value; Eval.PaymentKeyHash beneficiary;
                            Eval.PosixTime lower; Eval.PosixTime deadline ] ->
                            (match collect_signers
                                     (List.nth validator.Core.parameters 0).Core.span
                                     list_value with
                             | Error error -> Error error
                             | Ok (actual_type_name, elements, actual_max) ->
                                 if not
                                      (String.equal (key actual_type_name)
                                         (key list_type_name))
                                 then
                                   error_at validator.Core.span
                                     fixture_nominal_mismatch
                                     "injected list has the wrong nominal type name"
                                 else if not (Z.equal actual_max declared_max) then
                                   error_at validator.Core.span
                                     fixture_nominal_mismatch
                                     "injected list has the wrong maximum bound metadata"
                                 else if Z.gt declared_max (Z.of_int 8) then
                                   error_at validator.Core.span residual_bound_exceeded
                                     "A4f residual list bound is limited to 8"
                                 else if
                                   Z.gt (Z.of_int (List.length elements)) declared_max
                                 then
                                   error_at validator.Core.span residual_bound_exceeded
                                     "injected list exceeds its declared residual bound"
                                 else
                                   let rec bytes reversed = function
                                     | [] -> Ok (List.rev reversed)
                                     | Eval.PaymentKeyHash value :: rest ->
                                         bytes (value :: reversed) rest
                                     | _ :: _ ->
                                         error_at validator.Core.span
                                           fixture_nominal_mismatch
                                           "injected list contains a non-PaymentKeyHash element"
                                   in
                                   (match bytes [] elements with
                                    | Error error -> Error error
                                    | Ok signer_bytes ->
                                        if not (Z.fits_int lower)
                                           || not (Z.fits_int deadline) then
                                          error_at validator.Core.span fixture_time_range
                                            "fixture PosixTime values must fit the CPS integer representation"
                                        else
                                          Ok
                                            { contract; validator;
                                              source_filename = filename;
                                              source_content = source;
                                              list_type_name; declared_max;
                                              signer_bytes; beneficiary_bytes = beneficiary;
                                              validity_lower = lower; deadline }))
                        | _ ->
                            error_at validator.Core.span fixture_arity
                              "FC01 fixture arguments must be Signers, PaymentKeyHash, PosixTime, PosixTime")))
       | Ok _ ->
           error_at validator.Core.span unsupported_purpose
             "A4f FC01 requires a SPENDING validator")

let check_source ~filename source = Basic_check.check_source ~filename source

let prepare_source ?validator ~filename ~source arguments =
  match check_source ~filename source with
  | Error error -> Error error
  | Ok contract -> prepare_core ?validator ~filename ~source contract arguments

let builder_span = Runtime.builder_span
let backend_loc = Runtime.backend_loc

let required_time_int prepared (expression : Core.expr) =
  match expression.Core.node with
  | Core.Validity_starts_at_or_after _ ->
      Ok (Z.to_int prepared.deadline, Z.to_int prepared.validity_lower)
  | _ ->
      error_at expression.Core.span malformed_core
        "FC01 time lowering reached a non-validity expression"

let rec lower_expression prepared state ~membership_var (expression : Core.expr)
    continuation =
  match expression.Core.node with
  | Core.Parenthesized inner ->
      lower_expression prepared state ~membership_var inner continuation
  | Core.Signer_present _ ->
      let result, state = Runtime.fresh state "signer_result" expression.Core.span in
      let call =
        Builder.app (builder_span expression.Core.span)
          (Builder.var (builder_span expression.Core.span) membership_var)
          [ Builder.value (builder_span expression.Core.span)
              (Cps.VByteString (Bytes.of_string prepared.beneficiary_bytes)) ]
      in
      Ok
        (Builder.let_ (builder_span expression.Core.span) result call
           (Builder.cont_app (builder_span expression.Core.span) continuation
              [ Builder.var (builder_span expression.Core.span) result ]),
         state)
  | Core.Validity_starts_at_or_after _ ->
      (match required_time_int prepared expression with
       | Error error -> Error error
       | Ok (deadline, lower) ->
           Ok
             (Builder.prim (builder_span expression.Core.span) Cps.PLte
                [ Builder.int (builder_span expression.Core.span) deadline;
                  Builder.int (builder_span expression.Core.span) lower ]
                continuation,
              state))
  | _ ->
      error_at expression.Core.span unsupported_core_expression
        "unsupported Core expression reached the A4f lowerer"

let rec lower_sequence prepared state ~membership_var statements tail =
  match statements with
  | [] -> Ok (tail, state)
  | (statement : Core.statement) :: rest ->
      (match lower_sequence prepared state ~membership_var rest tail with
       | Error error -> Error error
       | Ok (tail_term, state) ->
           match statement.Core.node with
           | Core.Accept ->
               Ok
                 (Builder.halt (builder_span statement.Core.span)
                    (Builder.unit (builder_span statement.Core.span)), state)
           | Core.Require expression ->
               let continuation, state =
                 Runtime.fresh state "require_k" statement.Core.span
               in
               (match
                  lower_expression prepared state ~membership_var expression
                    continuation
                with
                | Error error -> Error error
                | Ok (condition, state) ->
                    let result, state =
                      Runtime.fresh state "require_ok" statement.Core.span
                    in
                    Ok
                      (Builder.letcont (builder_span statement.Core.span)
                         continuation [ result ]
                         (Builder.if_ (builder_span statement.Core.span)
                            (Builder.var (builder_span statement.Core.span) result)
                            tail_term
                            (Builder.error (builder_span statement.Core.span)
                               "AdaBasic REQUIRE failed"))
                         condition,
                       state))
           | Core.Reject message ->
               Ok (Builder.error (builder_span statement.Core.span) message, state)
           | _ ->
               error_at statement.Core.span unsupported_core_statement
                 "unsupported Core statement reached the A4f lowerer")

let unique_locations locations =
  let rec add seen reversed = function
    | [] -> List.rev reversed
    | (name, span) :: rest ->
        if List.mem_assoc name seen then add seen reversed rest
        else add ((name, span) :: seen) ((name, span) :: reversed) rest
  in
  add [] [] locations

let source_map_locs prepared state =
  let base = [ ("_program", prepared.validator.Core.span); ("ctx", prepared.validator.Core.span) ] in
  let all = unique_locations (List.rev_append base (Runtime.locations state)) in
  let generated = unique_locations (Runtime.locations state) in
  { Backend_input.loc_map =
      List.map (fun (name, span) -> (name, backend_loc span)) all;
    use_locs = List.map (fun (name, span) -> (name, backend_loc span)) generated;
    use_site_names = List.map fst generated;
    output_file = prepared.source_filename ^ ".uplc" }

let lower prepared =
  let terminal =
    Builder.error (builder_span prepared.validator.Core.span)
      "internal A4f lowering fallthrough"
  in
  let signer_expression_span, list_span, _ =
    Runtime.shared_signer_spans prepared.validator
  in
  let list_var, state = Runtime.fresh Runtime.initial_state "signer_list" list_span in
  let membership_var, state =
    Runtime.fresh state "signer_membership" signer_expression_span
  in
  let query_var, state =
    Runtime.fresh state "signer_query" signer_expression_span
  in
  match
    Runtime.build_membership_lambda state prepared.signer_bytes list_var query_var
      signer_expression_span
  with
  | Error error -> Error error
  | Ok (membership_lambda, state) ->
      (match
         lower_sequence prepared state ~membership_var prepared.validator.Core.body
           terminal
       with
       | Error error -> Error error
       | Ok (body, state) ->
           (match
              Runtime.build_shared_signer_scope prepared.signer_bytes state
                ~list_var ~membership_var ~list_span membership_lambda body
            with
            | Error error -> Error error
            | Ok (body, state) ->
                Ok
                  { program =
                      Builder.program
                        ~name:(prepared.contract.Core.name ^ "-a4f-"
                               ^ prepared.validator.Core.name)
                        ~params:[ "ctx" ] ~body ();
                    source_map_locs = source_map_locs prepared state }))

let lower_core ?validator ~filename ~source contract arguments =
  match prepare_core ?validator ~filename ~source contract arguments with
  | Error error -> Error error
  | Ok prepared -> lower prepared

let core_purpose_option validator =
  match core_purpose validator.Core.purpose with
  | Ok purpose -> Some purpose
  | Error _ -> None

let backend_input prepared lowering =
  { Backend_input.program = lowering.program;
    source_files =
      [ { Backend_input.path = prepared.source_filename;
          content = Some prepared.source_content } ];
    field_strategy = Backend_input.No_fields;
    language_id = "adabasic";
    language_version = "0.0.0";
    purpose = core_purpose_option prepared.validator;
    source_map_locs = Some lowering.source_map_locs }

let backend_config () =
  let config = Backend_config.default () in
  { config with
    language_id = "adabasic";
    language_version = "0.0.0";
    compiler_version = "adabasic-a4f";
    deterministic_seed = "adabasic-a4f";
    emit_source_map = true;
    residual_mode = Some Backend_artifacts.Fixture_residual }

let backend_error prepared diagnostics =
  let detail =
    String.concat "\n" (List.map Cabol_backend.Diagnostic.to_string diagnostics)
  in
  { Syntax.code = backend_failure;
    message =
      if detail = "" then "A4f backend produced no artifact"
      else "A4f backend produced no artifact: " ^ detail;
    span = prepared.validator.Core.span }

let compile_prepared prepared =
  match lower prepared with
  | Error error -> Error error
  | Ok lowering ->
      let input = backend_input prepared lowering in
      let config = backend_config () in
      (try
         let outcome = Compile.compile_from_cps config input in
         match outcome.Compile.artifacts with
         | None -> Error (backend_error prepared outcome.Compile.diagnostics)
         | Some _ -> Ok { prepared; lowering; input; config; outcome }
       with exn ->
         error_at prepared.validator.Core.span backend_failure
           (Printf.sprintf "A4f backend exception: %s" (Printexc.to_string exn)))

let compile_source ?validator ~filename ~source arguments =
  match prepare_source ?validator ~filename ~source arguments with
  | Error error -> Error error
  | Ok prepared -> compile_prepared prepared

let compile_core ?validator ~filename ~source contract arguments =
  match prepare_core ?validator ~filename ~source contract arguments with
  | Error error -> Error error
  | Ok prepared -> compile_prepared prepared

let evaluate_compiled compiled =
  match compiled.outcome.Compile.artifacts with
  | Some artifacts -> Eval_reference.evaluate_validator artifacts
  | None -> Eval_reference.Failure "A4f compile result has no artifacts"

let compile_and_evaluate ?validator ~filename ~source arguments =
  match compile_source ?validator ~filename ~source arguments with
  | Error error -> Error error
  | Ok compiled -> Ok (compiled, evaluate_compiled compiled)

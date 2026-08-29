(** A4c bounded SIGNER_PRESENT fixture lowering, extended in A4d with
    short-circuit Boolean graphs for the fixed pairwise 2-of-3 FC03 fixture.
    This is not a general N-of-M or threshold implementation. *)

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
  required_bytes : string;
  required_signers : (string * string) list;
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

let unknown_validator = "ABAS-A4C-E001"
let unsupported_purpose = "ABAS-A4C-E002"
let fixture_arity = "ABAS-A4C-E003"
let fixture_nominal_mismatch = "ABAS-A4C-E004"
let residual_bound_exceeded = "ABAS-A4C-E005"
let unsupported_core_expression = "ABAS-A4C-E006"
let unsupported_core_statement = "ABAS-A4C-E007"
let malformed_core = "ABAS-A4C-E008"
let fixture_missing_signer_present = "ABAS-A4C-E009"
let backend_failure = "ABAS-A4C-E010"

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
  let rec find = function
    | [] -> None
    | Core.List_declaration (declaration : Core.list_declaration) :: rest ->
        if String.equal (key declaration.Core.list_name) (key name) then
          Some declaration
        else find rest
    | Core.Enum_declaration _ :: rest | Core.Record_declaration _ :: rest
    | Core.Constr_declaration _ :: rest ->
        find rest
  in
  find contract.Core.type_declarations

let rec operand_name (expression : Core.expr) =
  match expression.Core.node with
  | Core.Parenthesized inner -> operand_name inner
  | Core.Name binding -> Ok (expression, binding)
  | _ ->
      error_at expression.Core.span unsupported_core_expression
        "A4c SIGNER_PRESENT operands must be visible parameter names"

let validate_operand (expression : Core.expr) =
  match operand_name expression with
  | Error error -> Error error
  | Ok (name_expression, binding) ->
      if binding.Core.kind <> Core.Parameter
         || not (same_type name_expression.Core.typ binding.Core.typ)
      then
        error_at expression.Core.span malformed_core
          "SIGNER_PRESENT operand binding is inconsistent"
      else Ok ()

let rec validate_expression (expression : Core.expr) :
    (Core.expr list, error) result =
  match expression.Core.node with
  | Core.Bool _ when same_type expression.Core.typ Core.Boolean -> Ok []
  | Core.Bool _ ->
      error_at expression.Core.span malformed_core
        "Boolean literal has a non-Boolean Core type"
  | Core.Signer_present { signers; signer } ->
      if not (same_type expression.Core.typ Core.Boolean) then
        error_at expression.Core.span malformed_core
          "SIGNER_PRESENT must have Boolean result type"
      else
        (match validate_operand signers with
         | Error error -> Error error
         | Ok () ->
             (match validate_operand signer with
              | Error error -> Error error
              | Ok () -> Ok [ expression ]))
  | Core.Parenthesized inner ->
      if not (same_type expression.Core.typ inner.Core.typ) then
        error_at expression.Core.span malformed_core
          "Parenthesized Core expression changed its type"
      else validate_expression inner
  | Core.Unary (Core.Not, inner) ->
      if not (same_type expression.Core.typ Core.Boolean)
         || not (same_type inner.Core.typ Core.Boolean) then
        error_at expression.Core.span malformed_core
          "NOT operand and result must be Boolean"
      else validate_expression inner
  | Core.Binary (Core.And, left, right)
  | Core.Binary (Core.Or, left, right) ->
      if not (same_type expression.Core.typ Core.Boolean)
         || not (same_type left.Core.typ Core.Boolean)
         || not (same_type right.Core.typ Core.Boolean)
      then
        error_at expression.Core.span malformed_core
          "logical Core operands and result must be Boolean"
      else
        (match validate_expression left, validate_expression right with
         | Error error, _ | _, Error error -> Error error
         | Ok left_intrinsic, Ok right_intrinsic ->
             Ok (left_intrinsic @ right_intrinsic))
  | Core.Name _ ->
      error_at expression.Core.span unsupported_core_expression
        "A4c supports names only as SIGNER_PRESENT operands"
  | Core.Int _ | Core.Enum_constructor _ | Core.Time _ | Core.Keyhash _ | Core.Call _
  | Core.Validity_starts_at_or_after _
  | Core.Output_paid_to _ | Core.Transaction_signed_by _
  | Core.Transaction_validity_starts_at_or_after _
  | Core.Transaction_validity_starts_after _
  | Core.Value_paid_to_at_least _ | Core.Sha2_256_equals _
  | Core.Transaction_outputs _
  | Core.Field_projection _ | Core.Unary _ | Core.Binary _ ->
      error_at expression.Core.span unsupported_core_expression
        "unsupported Core expression in the A4c lowering wedge"

type statement_shape = {
  intrinsic : Core.expr list;
  falls_through : bool;
}

let append_intrinsics left right = left @ right

let rec subst_core env (expression : Core.expr) : Core.expr =
  match expression.Core.node with
  | Core.Name binding -> (
      match List.assoc_opt (key binding.Core.declared_name) env with
      | Some replacement -> replacement
      | None -> expression)
  | Core.Parenthesized inner -> subst_core env inner
  | Core.Unary (Core.Not, inner) ->
      { expression with
        Core.node = Core.Unary (Core.Not, subst_core env inner) }
  | _ -> expression

let rec is_membership_bool (expression : Core.expr) =
  match expression.Core.node with
  | Core.Signer_present _ | Core.Transaction_signed_by _ -> true
  | Core.Parenthesized inner | Core.Unary (Core.Not, inner) ->
      is_membership_bool inner
  | _ -> false

(** Inline LET-bound membership booleans and rewrite
    [IF NOT mem THEN REJECT] to [REQUIRE mem], so residual lowering sees the
    same SIGNER_PRESENT (or HAS_SIGNER) intrinsic as a bare REQUIRE. *)
let rec desugar_membership env (statements : Core.statement list) =
  match statements with
  | [] -> []
  | statement :: rest ->
      (match statement.Core.node with
       | Core.Bind (name, expression) ->
           let expression = subst_core env expression in
           let env =
             List.filter
               (fun (bound, _) -> bound <> key name.Core.declared_name)
               env
           in
           if is_membership_bool expression then
             desugar_membership
               ((key name.Core.declared_name, expression) :: env)
               rest
           else
             { statement with Core.node = Core.Bind (name, expression) }
             :: desugar_membership env rest
       | Core.If (test, then_body, else_body) ->
           let test = subst_core env test in
           let then_body = desugar_membership env then_body in
           let else_body = desugar_membership env else_body in
           (match test.Core.node, then_body, else_body with
            | Core.Unary (Core.Not, inner),
              [ { Core.node = Core.Reject _; _ } ],
              []
              when is_membership_bool inner ->
                { statement with Core.node = Core.Require inner }
                :: desugar_membership env rest
            | _ ->
                { statement with
                  Core.node = Core.If (test, then_body, else_body) }
                :: desugar_membership env rest)
       | Core.Require expression ->
           { statement with
             Core.node = Core.Require (subst_core env expression) }
           :: desugar_membership env rest
       | _ -> statement :: desugar_membership env rest)

let rec validate_sequence (statements : Core.statement list) :
    (statement_shape, error) result =
  match statements with
  | [] -> Ok { intrinsic = []; falls_through = true }
  | (statement : Core.statement) :: rest ->
      let validate_tail current_shape =
        if not current_shape.falls_through then
          (match rest with
           | [] -> Ok current_shape
           | trailing :: _ ->
               error_at trailing.Core.span unsupported_core_statement
                 "statement follows a terminal Core statement")
        else
          (match validate_sequence rest with
           | Error error -> Error error
           | Ok tail_shape ->
               Ok
                 { intrinsic =
                     append_intrinsics current_shape.intrinsic
                       tail_shape.intrinsic;
                   falls_through = tail_shape.falls_through })
      in
      (match statement.Core.node with
       | Core.Require expression ->
           (match validate_expression expression with
            | Error error -> Error error
            | Ok intrinsic ->
                validate_tail { intrinsic; falls_through = true })
       | Core.If (test, then_body, else_body) ->
           if then_body = [] || else_body = [] then
             error_at statement.Core.span malformed_core
               "IF branches must be non-empty in checked Core"
           else
             (match validate_expression test with
              | Error error -> Error error
              | Ok test_intrinsic ->
                  (match validate_sequence then_body with
                   | Error error -> Error error
                   | Ok then_shape ->
                       (match validate_sequence else_body with
                        | Error error -> Error error
                        | Ok else_shape ->
                            validate_tail
                              { intrinsic =
                                  append_intrinsics test_intrinsic
                                    (append_intrinsics then_shape.intrinsic
                                       else_shape.intrinsic);
                                falls_through =
                                  then_shape.falls_through
                                  || else_shape.falls_through })))
       | Core.Accept | Core.Reject _ ->
           validate_tail { intrinsic = []; falls_through = false }
       | Core.Declare _ | Core.Assign _ | Core.Bind _ | Core.Select _
       | Core.For_each _ | Core.Reduce_transaction_outputs _
       | Core.With_as _ | Core.Match_as _ ->
           error_at statement.Core.span unsupported_core_statement
             "unsupported Core statement in the A4c lowering wedge")

let find_parameter parameters binding =
  List.find_opt (fun candidate -> same_binding candidate binding) parameters

let intrinsic_operands (expression : Core.expr) =
  match expression.Core.node with
  | Core.Signer_present { signers; signer } ->
      (match operand_name signers, operand_name signer with
       | Ok (_, signers_binding), Ok (_, signer_binding) ->
           Ok (signers, signers_binding, signer, signer_binding)
       | Error error, _ | _, Error error -> Error error)
  | _ ->
      error_at expression.Core.span malformed_core
        "Core shape inventory contained a non-SIGNER_PRESENT expression"

let validate_intrinsic_bindings validator expression =
  match intrinsic_operands expression with
  | Error error -> Error error
  | Ok (signers, signers_binding, signer, signer_binding) ->
      (match find_parameter validator.Core.parameters signers_binding with
       | None ->
           error_at signers.Core.span fixture_nominal_mismatch
             "SIGNER_PRESENT list operand is not a visible validator parameter"
       | Some visible_signers ->
           (match find_parameter validator.Core.parameters signer_binding with
            | None ->
                error_at signer.Core.span fixture_nominal_mismatch
                  "SIGNER_PRESENT signer operand is not a visible validator parameter"
            | Some visible_signer ->
                if not (same_binding visible_signers signers_binding)
                   || not (same_binding visible_signer signer_binding)
                then
                  error_at expression.Core.span malformed_core
                    "SIGNER_PRESENT parameter binding is inconsistent"
                else Ok (signers, signer)))

let validate_type_and_bound contract signers_expression =
  match signers_expression.Core.typ with
  | Core.List (reference, Core.PaymentKeyHash, max_size) ->
      (match list_declaration contract reference.Core.name with
       | None ->
           error_at signers_expression.Core.span fixture_nominal_mismatch
             "SIGNER_PRESENT list type has no matching nominal declaration"
       | Some (declaration : Core.list_declaration) ->
           if declaration.Core.element_type <> Core.PaymentKeyHash
              || not (Z.equal declaration.Core.max_size max_size)
           then
             error_at signers_expression.Core.span fixture_nominal_mismatch
               "SIGNER_PRESENT list declaration metadata is inconsistent"
           else if Z.sign max_size < 0 then
             error_at signers_expression.Core.span residual_bound_exceeded
               "A4c residual list bound must be non-negative"
           else Ok (declaration.Core.list_name, max_size))
  | Core.List _ ->
      error_at signers_expression.Core.span fixture_nominal_mismatch
        "SIGNER_PRESENT list operand must contain PaymentKeyHash elements"
  | _ ->
      error_at signers_expression.Core.span fixture_nominal_mismatch
        "SIGNER_PRESENT first operand must be a declared bounded list"

let validate_parameter_inventory contract validator =
  let duplicate_name names (parameter : Core.binding) =
    List.exists
      (fun (name : string) -> String.equal name (key parameter.Core.declared_name))
      names
  in
  match validator.Core.parameters with
  | [] ->
      error_at validator.Core.span fixture_arity
        "A4d fixtures require a list parameter and at least one required signer parameter"
  | list_parameter :: required_parameters ->
      if list_parameter.Core.kind <> Core.Parameter then
        error_at list_parameter.Core.span malformed_core
          "validator's first parameter must have Parameter binding kind"
      else if required_parameters = [] then
        error_at validator.Core.span fixture_arity
          "A4d fixtures require at least one required signer parameter"
      else
        let rec unique names = function
          | [] -> Ok ()
          | parameter :: rest ->
              if duplicate_name names parameter then
                error_at parameter.Core.span malformed_core
                  "validator parameters contain a duplicate or case-folded name"
              else unique (key parameter.Core.declared_name :: names) rest
        in
        (match unique [] validator.Core.parameters with
         | Error error -> Error error
         | Ok () ->
             let list_expression : Core.expr =
               { Core.node = Core.Name list_parameter;
                 typ = list_parameter.Core.typ;
                 span = list_parameter.Core.span }
             in
             (match list_parameter.Core.typ with
              | Core.List (reference, Core.PaymentKeyHash, declared_max) ->
                  (match list_declaration contract reference.Core.name with
                   | Some (declaration : Core.list_declaration)
                     when declaration.Core.element_type = Core.PaymentKeyHash
                          && Z.equal declaration.Core.max_size declared_max ->
                       let rec required = function
                         | [] -> Ok (list_parameter, required_parameters,
                                     declaration.Core.list_name, declared_max)
                         | parameter :: _rest when
                             parameter.Core.kind <> Core.Parameter ->
                             error_at parameter.Core.span malformed_core
                               "required signer parameter has the wrong binding kind"
                         | parameter :: _rest when
                             not (same_type parameter.Core.typ Core.PaymentKeyHash) ->
                             error_at parameter.Core.span fixture_nominal_mismatch
                               "required signer parameters must be PaymentKeyHash"
                         | _ :: rest -> required rest
                       in
                       required required_parameters
                   | _ ->
                       error_at list_expression.Core.span fixture_nominal_mismatch
                         "SIGNER_PRESENT list declaration metadata is inconsistent")
              | Core.List _ ->
                  error_at list_expression.Core.span fixture_nominal_mismatch
                    "SIGNER_PRESENT list parameter must contain PaymentKeyHash elements"
              | _ ->
                  error_at list_expression.Core.span fixture_nominal_mismatch
                    "validator's first parameter must be a declared bounded list"))

let prepare_core ?validator ~filename ~source (contract : Core.contract)
    (arguments : Eval.value list) : (prepared, error) result =
  match find_validator ?validator contract with
  | None ->
      error_at contract.Core.span unknown_validator
        "selected validator is unknown or validator selection is ambiguous"
  | Some validator ->
      (match core_purpose validator.Core.purpose with
       | Error error -> Error error
       | Ok purpose ->
           ignore purpose;
           if contract.Core.functions <> [] then
             (match contract.Core.functions with
              | definition :: _ ->
                  error_at definition.Core.span unsupported_core_statement
                    "functions are outside the A4c Core lowering subset"
              | [] ->
                  error_at contract.Core.span malformed_core
                    "Core function inventory changed during A4c preparation")
           else
             (match validate_parameter_inventory contract validator with
              | Error error -> Error error
              | Ok (list_parameter, required_parameters, list_type_name,
                   declared_max) ->
               match validate_sequence
                       (desugar_membership [] validator.Core.body) with
              | Error error -> Error error
              | Ok { intrinsic = []; falls_through = true } ->
                  error_at validator.Core.span malformed_core
                    "validator Core body falls through without a terminal"
              | Ok { intrinsic = _ :: _; falls_through = true } ->
                  error_at validator.Core.span malformed_core
                    "validator Core body falls through without a terminal"
              | Ok { intrinsic = []; falls_through = false } ->
                  error_at validator.Core.span fixture_missing_signer_present
                    "selected validator contains no SIGNER_PRESENT intrinsic"
              | Ok { intrinsic = expression :: rest; falls_through = false } ->
                  (match
                     validate_intrinsic_bindings validator expression,
                     intrinsic_operands expression
                   with
                   | Error error, _ | _, Error error -> Error error
                   | Ok (signers_expression, signer_expression),
                     Ok (_, first_signers_binding, _, first_signer_binding) ->
                       let list_parameter_ok =
                         same_binding list_parameter first_signers_binding
                       in
                       let required_parameter_ok =
                         List.exists
                           (fun parameter ->
                             same_binding parameter first_signer_binding)
                           required_parameters
                       in
                       if not list_parameter_ok then
                         error_at signers_expression.Core.span fixture_arity
                           "SIGNER_PRESENT list operand must be the validator's first parameter"
                       else if not required_parameter_ok then
                         error_at signer_expression.Core.span
                           fixture_nominal_mismatch
                           "SIGNER_PRESENT required operand must be a visible required signer parameter"
                       else
                         let rec validate_remaining = function
                           | [] -> Ok ()
                           | next :: remaining ->
                               (match
                                  validate_intrinsic_bindings validator next,
                                  intrinsic_operands next
                                with
                                | Error error, _ | _, Error error -> Error error
                                | Ok _, Ok (_, next_signers_binding, _, next_signer_binding) ->
                                    if same_binding list_parameter next_signers_binding
                                       && List.exists
                                            (fun parameter ->
                                              same_binding parameter next_signer_binding)
                                            required_parameters
                                    then validate_remaining remaining
                                    else
                                      error_at next.Core.span
                                        fixture_nominal_mismatch
                                        "all SIGNER_PRESENT intrinsics must use the first list and a visible required signer parameter")
                         in
                         (match validate_remaining rest with
                        | Error error -> Error error
                        | Ok () ->
                            (match
                               validate_type_and_bound contract
                                 signers_expression
                             with
                             | Error error -> Error error
                             | Ok _ ->
                                 (match arguments with
                                  | list_value :: required_values
                                    when List.length required_values =
                                         List.length required_parameters ->
                                      let list_span = signers_expression.Core.span in
                                      let required_span = signer_expression.Core.span in
                                      (match list_value with
                                       | Eval.List
                                           { type_name; elements; max_size } ->
                                           if not
                                               (String.equal (key type_name)
                                                  (key list_type_name))
                                           then
                                             error_at list_span
                                               fixture_nominal_mismatch
                                               "injected list has the wrong nominal type name"
                                           else if not (Z.equal max_size declared_max) then
                                             error_at list_span
                                               fixture_nominal_mismatch
                                               "injected list has the wrong maximum bound metadata"
                                           else if
                                             Z.gt (Z.of_int (List.length elements))
                                               declared_max
                                           then
                                             error_at list_span
                                               residual_bound_exceeded
                                               "injected list exceeds its declared residual bound"
                                           else
                                             let rec collect reversed = function
                                               | [] -> Ok (List.rev reversed)
                                               | Eval.PaymentKeyHash bytes :: tail ->
                                                   collect (bytes :: reversed) tail
                                               | _ :: _ ->
                                                   error_at list_span
                                                     fixture_nominal_mismatch
                                                     "injected list contains a non-PaymentKeyHash element"
                                             in
                                             (match collect [] elements with
                                              | Error error -> Error error
                                              | Ok signer_bytes ->
                                                  let rec collect_required reversed
                                                      (parameters : Core.binding list)
                                                      values =
                                                    match parameters, values with
                                                    | [], [] -> Ok (List.rev reversed)
                                                    | parameter :: parameters,
                                                      value :: values ->
                                                        (match value with
                                                         | Eval.PaymentKeyHash bytes ->
                                                             collect_required
                                                               ((parameter.Core.declared_name,
                                                                 bytes) :: reversed)
                                                               parameters values
                                                         | _ ->
                                                             error_at required_span
                                                               fixture_nominal_mismatch
                                                               "required signer fixture must be PaymentKeyHash")
                                                    | _ ->
                                                        error_at validator.Core.span fixture_arity
                                                          "required signer fixture arity changed"
                                                  in
                                                  (match
                                                     collect_required []
                                                       required_parameters required_values
                                                   with
                                                   | Error error -> Error error
                                                   | Ok required_signers ->
                                                       (match required_signers with
                                                        | (_, required_bytes) :: _ ->
                                                            Ok
                                                              { contract;
                                                                validator;
                                                                source_filename = filename;
                                                                source_content = source;
                                                                list_type_name;
                                                                declared_max;
                                                                signer_bytes;
                                                                required_bytes;
                                                                required_signers }
                                                        | [] ->
                                                            error_at validator.Core.span
                                                              fixture_arity
                                                              "required signer set must not be empty")))
                                       | _ ->
                                           error_at list_span fixture_nominal_mismatch
                                             "injected fixture must begin with a nominal Signers list")
                                  | _ ->
                                      error_at validator.Core.span fixture_arity
                                        "fixture arguments must match the validator parameter arity"))))))

let check_source ~filename source = Basic_check.check_source ~filename source

let contains_text haystack needle =
  let haystack_length = String.length haystack in
  let needle_length = String.length needle in
  let rec search index =
    if index + needle_length > haystack_length then false
    else if String.sub haystack index needle_length = needle then true
    else search (index + 1)
  in
  search 0

let prepare_source ?validator ~filename ~source arguments =
  match check_source ~filename source with
  | Error error
    when String.equal error.Syntax.code Basic_check.unsupported_surface
         && contains_text error.Syntax.message "unsupported validator purpose" ->
      Error { error with Syntax.code = unsupported_purpose }
  | Error error -> Error error
  | Ok contract -> prepare_core ?validator ~filename ~source contract arguments

let initial_state = Runtime.initial_state
let fresh = Runtime.fresh
let backend_loc = Runtime.backend_loc
let builder_span = Runtime.builder_span

let required_bytes_for prepared expression =
  match operand_name expression with
  | Error error -> Error error
  | Ok (_, binding) ->
      (match
         List.find_opt
           (fun (name, _) ->
             String.equal (key name) (key binding.Core.declared_name))
           prepared.required_signers
       with
       | Some (_, bytes) -> Ok bytes
       | None ->
           error_at expression.Core.span fixture_nominal_mismatch
             "SIGNER_PRESENT required operand is not in the prepared signer set")

let rec lower_expression prepared state ~membership_var (expression : Core.expr)
    continuation =
  match expression.Core.node with
  | Core.Bool value when same_type expression.Core.typ Core.Boolean ->
      Ok
        (Builder.cont_app (builder_span expression.Core.span) continuation
           [ Builder.bool (builder_span expression.Core.span) value ],
         state)
  | Core.Parenthesized inner ->
      lower_expression prepared state ~membership_var inner continuation
  | Core.Unary (Core.Not, inner)
    when same_type expression.Core.typ Core.Boolean
         && same_type inner.Core.typ Core.Boolean ->
      let inner_continuation, state =
        fresh state "not_k" expression.Core.span
      in
      let inner_result, state =
        fresh state "not_arg" expression.Core.span
      in
      let result_span = builder_span expression.Core.span in
      let body =
        Builder.if_ result_span
          (Builder.var result_span inner_result)
          (Builder.cont_app result_span continuation
             [ Builder.bool result_span false ])
          (Builder.cont_app result_span continuation
             [ Builder.bool result_span true ])
      in
      (match
         lower_expression prepared state ~membership_var inner
           inner_continuation
       with
       | Error error -> Error error
       | Ok (inner_term, state) ->
           Ok
             (Builder.letcont result_span inner_continuation [ inner_result ]
                body inner_term,
              state))
  | Core.Signer_present { signers = _; signer } ->
      (match required_bytes_for prepared signer with
       | Error error -> Error error
       | Ok required_bytes ->
           let result, state =
             fresh state "signer_result" expression.Core.span
           in
           let call =
             Builder.app (builder_span expression.Core.span)
               (Builder.var (builder_span expression.Core.span) membership_var)
               [ Builder.value (builder_span signer.Core.span)
                   (Cps.VByteString (Bytes.of_string required_bytes)) ]
           in
           Ok
             (Builder.let_ (builder_span expression.Core.span) result call
                (Builder.cont_app (builder_span expression.Core.span)
                   continuation
                   [ Builder.var (builder_span expression.Core.span) result ]),
              state))
  | Core.Binary ((Core.And as operator), left, right)
  | Core.Binary ((Core.Or as operator), left, right)
    when same_type expression.Core.typ Core.Boolean
         && same_type left.Core.typ Core.Boolean
         && same_type right.Core.typ Core.Boolean ->
      let left_continuation, state =
        fresh state "logical_left_k" expression.Core.span
      in
      let left_result, state =
        fresh state "logical_left_result" expression.Core.span
      in
      (match lower_expression prepared state ~membership_var right continuation with
       | Error error -> Error error
       | Ok (right_term, state) ->
           let result_span = builder_span expression.Core.span in
           let continuation_branch value =
             Builder.cont_app result_span continuation
               [ Builder.bool result_span value ]
           in
           let branches =
             match operator with
             | Core.And -> Ok (right_term, continuation_branch false)
             | Core.Or -> Ok (continuation_branch true, right_term)
             | _ ->
                 error_at expression.Core.span unsupported_core_expression
                   "non-logical operator reached the A4d lowerer"
           in
           (match branches with
            | Error error -> Error error
            | Ok (then_branch, else_branch) ->
                let body =
                  Builder.if_ result_span
                    (Builder.var result_span left_result)
                    then_branch else_branch
                in
                (match
                   lower_expression prepared state ~membership_var left
                     left_continuation
                 with
                 | Error error -> Error error
                 | Ok (left_term, state) ->
                     Ok
                       (Builder.letcont result_span left_continuation [ left_result ]
                          body left_term,
                        state))))
  | _ ->
      error_at expression.Core.span unsupported_core_expression
        "unsupported Core expression reached the A4c lowerer"

let rec lower_sequence prepared state ~membership_var statements tail =
  match statements with
  | [] -> Ok (tail, state)
  | (statement : Core.statement) :: rest ->
      (match lower_sequence prepared state ~membership_var rest tail with
       | Error error -> Error error
       | Ok (tail_term, state) ->
           lower_statement prepared state ~membership_var statement tail_term)

and lower_statement prepared state ~membership_var (statement : Core.statement)
    tail =
  match statement.Core.node with
  | Core.Accept ->
      Ok (Builder.halt (builder_span statement.Core.span)
            (Builder.unit (builder_span statement.Core.span)), state)
  | Core.Reject message ->
      Ok (Builder.error (builder_span statement.Core.span) message, state)
  | Core.Require expression ->
      let continuation, state =
        fresh state "require_k" statement.Core.span
      in
      (match
         lower_expression prepared state ~membership_var expression continuation
       with
       | Error error -> Error error
       | Ok (condition, state) ->
           let result, state =
             fresh state "require_ok" statement.Core.span
           in
           Ok
             (Builder.letcont (builder_span statement.Core.span) continuation
                [ result ]
                (Builder.if_ (builder_span statement.Core.span)
                   (Builder.var (builder_span statement.Core.span)
                      result) tail
                   (Builder.error (builder_span statement.Core.span)
                      "AdaBasic REQUIRE failed"))
                condition,
              state))
  | Core.If (test, then_body, else_body) ->
      let then_tail = tail in
      (match lower_sequence prepared state ~membership_var then_body then_tail with
       | Error error -> Error error
       | Ok (then_term, state) ->
           (match lower_sequence prepared state ~membership_var else_body tail with
            | Error error -> Error error
            | Ok (else_term, state) ->
                let continuation, state =
                  fresh state "if_k" statement.Core.span
                in
                (match
                   lower_expression prepared state ~membership_var test continuation
                 with
                 | Error error -> Error error
                 | Ok (condition, state) ->
                     let result, state =
                       fresh state "if_condition" statement.Core.span
                     in
                     Ok
                       (Builder.letcont (builder_span statement.Core.span)
                          continuation [ result ]
                          (Builder.if_ (builder_span statement.Core.span)
                             (Builder.var (builder_span statement.Core.span)
                                result) then_term else_term)
                          condition,
                        state))))
  | Core.Declare _ | Core.Assign _ | Core.Bind _ | Core.Select _
  | Core.For_each _ | Core.Reduce_transaction_outputs _
  | Core.With_as _ | Core.Match_as _ ->
      error_at statement.Core.span unsupported_core_statement
        "unsupported Core statement reached the A4c lowerer"

let unique_locations locations =
  let rec add seen reversed = function
    | [] -> List.rev reversed
    | (name, span) :: rest ->
        if List.mem_assoc name seen then add seen reversed rest
        else add ((name, span) :: seen) ((name, span) :: reversed) rest
  in
  add [] [] locations

let lowering_locations prepared state =
  let base =
    [ ("_program", prepared.validator.Core.span);
      ("ctx", prepared.validator.Core.span) ]
  in
  unique_locations (List.rev_append base (Runtime.locations state))

let source_map_locs prepared state : Backend_input.source_map_locs =
  let locs = lowering_locations prepared state in
  let generated_locs =
    unique_locations (Runtime.locations state)
  in
  let loc_map = List.map (fun (name, span) -> (name, backend_loc span)) locs in
  let use_locs =
    List.map (fun (name, span) -> (name, backend_loc span)) generated_locs
  in
  { Backend_input.loc_map;
    use_locs;
    use_site_names = List.map fst generated_locs;
    output_file = prepared.source_filename ^ ".uplc" }

let validate_prepared_core prepared =
  prepare_core ~validator:prepared.validator.Core.name
    ~filename:prepared.source_filename ~source:prepared.source_content
    prepared.contract
    (Eval.List
       { type_name = prepared.list_type_name;
         elements = List.map (fun bytes -> Eval.PaymentKeyHash bytes)
           prepared.signer_bytes;
         max_size = prepared.declared_max }
     :: List.map (fun (_, bytes) -> Eval.PaymentKeyHash bytes)
          prepared.required_signers)

let lower prepared =
  match validate_prepared_core prepared with
  | Error error -> Error error
  | Ok _ ->
      let terminal = Builder.error (builder_span prepared.validator.Core.span)
          "internal A4c lowering fallthrough" in
      let expression_span, list_span, signer_span =
        Runtime.shared_signer_spans prepared.validator
      in
      let list_var, state =
        fresh initial_state "signer_list" list_span
      in
      let membership_var, state =
        fresh state "signer_membership" expression_span
      in
      let query_var, state =
        fresh state "signer_query" signer_span
      in
      (match
         Runtime.build_membership_lambda state prepared.signer_bytes list_var
           query_var signer_span
       with
       | Error error -> Error error
       | Ok (membership_lambda, state) ->
           (match
              lower_sequence prepared state ~membership_var
                (desugar_membership [] prepared.validator.Core.body)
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
                     let program =
                       Builder.program
                         ~name:(prepared.contract.Core.name ^ "-a4c-"
                                ^ prepared.validator.Core.name)
                         ~params:[ "ctx" ] ~body ()
                     in
                     Ok
                       { program;
                         source_map_locs = source_map_locs prepared state })))

let lower_core ?validator ~filename ~source contract arguments =
  match prepare_core ?validator ~filename ~source contract arguments with
  | Error error -> Error error
  | Ok prepared -> lower prepared

let backend_input prepared lowering : Backend_input.t =
  let purpose =
    match core_purpose prepared.validator.Core.purpose with
    | Ok purpose -> Some purpose
    | Error _ -> None
  in
  { Backend_input.program = lowering.program;
    source_files =
      [ { Backend_input.path = prepared.source_filename;
          content = Some prepared.source_content } ];
    field_strategy = Backend_input.No_fields;
    language_id = "adabasic";
    language_version = "0.0.0";
    purpose;
    source_map_locs = Some lowering.source_map_locs }

let backend_config () : Backend_config.t =
  let config = Backend_config.default () in
  { config with
    language_id = "adabasic";
    language_version = "0.0.0";
    compiler_version = "adabasic-a4c";
    deterministic_seed = "adabasic-a4c";
    emit_source_map = true;
    residual_mode = Some Backend_artifacts.Fixture_residual }

let backend_error prepared diagnostics =
  let detail =
    String.concat "\n" (List.map Cabol_backend.Diagnostic.to_string diagnostics)
  in
  { Syntax.code = backend_failure;
    message =
      if String.equal detail "" then "A4c backend produced no artifact"
      else "A4c backend produced no artifact: " ^ detail;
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
           (Printf.sprintf "A4c backend exception: %s" (Printexc.to_string exn)))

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
  | None -> Eval_reference.Failure "A4c compile result has no artifacts"

let compile_and_evaluate ?validator ~filename ~source arguments =
  match compile_source ?validator ~filename ~source arguments with
  | Error error -> Error error
  | Ok compiled -> Ok (compiled, evaluate_compiled compiled)

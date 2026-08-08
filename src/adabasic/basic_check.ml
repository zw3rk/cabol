open Syntax
open Syntax_ast

module String_map = Map.Make (String)
module String_set = Set.Make (String)

type error = Syntax.error

let unknown_type = Basic_type_check.unknown_type
let duplicate_type = Basic_type_check.duplicate_type
let duplicate_constructor = Basic_type_check.duplicate_constructor
let duplicate_field = Basic_type_check.duplicate_field
let unknown_constructor = Basic_type_check.unknown_constructor
let ambiguous_constructor = Basic_type_check.ambiguous_constructor
let unknown_field = Basic_type_check.unknown_field
let invalid_projection_receiver = "ABAS-E2219"
let invalid_collection_bound = Basic_type_check.invalid_collection_bound
let invalid_list_element = Basic_type_check.invalid_list_element
let invalid_recursive_type = Basic_type_check.invalid_recursive_type
let duplicate_binding = "ABAS-E2202"
let shadowed_binding = "ABAS-E2203"
let undefined_name = "ABAS-E2204"
let use_before_assignment = "ABAS-E2205"
let type_mismatch = "ABAS-E2206"
let invalid_operator = "ABAS-E2207"
let invalid_condition = "ABAS-E2208"
let immutable_assignment = "ABAS-E2209"
let unsupported_surface = "ABAS-E2210"
let missing_terminal = "ABAS-E2211"
let unreachable_statement = "ABAS-E2212"
let max_static_collection_bound =
  Basic_type_check.max_static_collection_bound

let error_to_string = Syntax.error_to_string

let error_at span code message = Error { code; message; span }
let key name = String.lowercase_ascii name

let parse_type resolver (name : type_name) =
  Basic_type_check.resolve_type resolver name

let purpose = function
  | Spending -> Ok Basic_core.Spending
  | Minting -> Ok Basic_core.Minting
  | Certifying -> Ok Basic_core.Certifying
  | Rewarding -> Ok Basic_core.Rewarding
  | Voting -> Ok Basic_core.Voting
  | Proposing -> Ok Basic_core.Proposing
  | Unsupported_purpose identifier ->
      error_at identifier.span unsupported_surface
        (Printf.sprintf "unsupported validator purpose %S" identifier.spelling)

let same_type left right = left = right

type environment = Basic_core.binding String_map.t

type flow = {
  statements : Basic_core.statement list;
  environment : environment;
  scope_keys : String_set.t;
  assigned : String_set.t;
  falls_through : bool;
  next_id : int;
}

let binding_keys environment =
  String_map.fold (fun name _ names -> String_set.add name names)
    environment String_set.empty

let keep_visible environment assigned =
  String_set.filter (fun name -> String_map.mem name environment) assigned

let add_binding environment scope_keys assigned binding name_span =
  let name = key binding.Basic_core.declared_name in
  if String_set.mem name scope_keys then
    error_at name_span duplicate_binding
      (Printf.sprintf "duplicate or case-folded binding %S"
         binding.Basic_core.declared_name)
  else if String_map.mem name environment then
    error_at name_span shadowed_binding
      (Printf.sprintf "binding %S shadows a visible outer binding"
         binding.Basic_core.declared_name)
  else Ok (String_map.add name binding environment, assigned)

let lookup_assigned environment assigned (name : Syntax_ast.identifier) =
  match String_map.find_opt (key name.spelling) environment with
  | None ->
      error_at name.span undefined_name
        (Printf.sprintf "undefined name %S" name.spelling)
  | Some binding ->
      let binding_key = key binding.Basic_core.declared_name in
      if not (String_set.mem binding_key assigned) then
        error_at name.span use_before_assignment
          (Printf.sprintf "name %S is used before definite assignment"
             name.spelling)
      else Ok binding

let expr span typ node : Basic_core.expr = { node; typ; span }

let constructor_expr resolver ?expected span
    (identifier : Syntax_ast.identifier) =
  match Basic_type_check.resolve_constructor resolver ?expected identifier with
  | Error error -> Error error
  | Ok { Basic_type_check.constructor; typ } ->
      Ok (expr span typ (Basic_core.Enum_constructor constructor))

let literal_expr resolver ?expected span = function
  | Integer_literal value ->
      Ok (expr span Basic_core.Integer (Basic_core.Int value))
  | Boolean_literal value ->
      Ok (expr span Basic_core.Boolean (Basic_core.Bool value))
  | String_literal _ ->
      error_at span unsupported_surface
        "string literals are diagnostic text, not a typed expression"
  | Enum_constructor_literal identifier ->
      constructor_expr resolver ?expected span identifier

let operator_name = function
  | Multiply -> "*"
  | Divide -> "/"
  | Add -> "+"
  | Subtract -> "-"
  | Equal -> "="
  | Not_equal -> "<>"
  | Less -> "<"
  | Less_equal -> "<="
  | Greater -> ">"
  | Greater_equal -> ">="

let core_binary_operator = function
  | Multiply -> Basic_core.Multiply
  | Divide -> Basic_core.Divide
  | Add -> Basic_core.Add
  | Subtract -> Basic_core.Subtract
  | Equal -> Basic_core.Equal
  | Not_equal -> Basic_core.Not_equal
  | Less -> Basic_core.Less
  | Less_equal -> Basic_core.Less_equal
  | Greater -> Basic_core.Greater
  | Greater_equal -> Basic_core.Greater_equal

let rec check_expr resolver environment assigned ?expected
    (source : Syntax_ast.expr) =
  match source.node with
  | Integer value ->
      Ok (expr source.span Basic_core.Integer (Basic_core.Int value))
  | Boolean value ->
      Ok (expr source.span Basic_core.Boolean (Basic_core.Bool value))
  | String _ ->
      error_at source.span unsupported_surface
        "string literals are only valid as REJECT messages"
  | Identifier name ->
      (match String_map.find_opt (key name.spelling) environment with
       | Some _ ->
           (match lookup_assigned environment assigned name with
            | Error error -> Error error
            | Ok binding ->
                Ok
                  (expr source.span binding.Basic_core.typ
                     (Basic_core.Name binding)))
       | None ->
           constructor_expr resolver ?expected source.span name)
  | Field_projection (receiver, field) ->
      (match check_expr resolver environment assigned receiver with
       | Error error -> Error error
       | Ok checked_receiver ->
           (match checked_receiver.typ with
            | Basic_core.Record reference ->
                (match
                   Basic_type_check.find_record_field resolver reference field
                 with
                 | Error error -> Error error
                 | Ok core_field ->
                     Ok
                       (expr source.span core_field.typ
                          (Basic_core.Field_projection
                             (checked_receiver, core_field))))
            | _ ->
                error_at source.span invalid_projection_receiver
                  "record projection requires a record receiver"))
  | Parenthesized inner ->
      (match check_expr resolver environment assigned ?expected inner with
       | Error error -> Error error
       | Ok checked ->
           Ok (expr source.span checked.typ (Basic_core.Parenthesized checked)))
  | Unary (operator, inner) ->
      (match check_expr resolver environment assigned inner with
       | Error error -> Error error
       | Ok checked ->
           if checked.typ <> Basic_core.Integer then
             error_at source.span invalid_operator
               (Printf.sprintf "unary %s requires Integer"
                  (match operator with Negate -> "-" | Positive -> "+"))
           else
             let core_operator =
               match operator with
               | Negate -> Basic_core.Negate
               | Positive -> Basic_core.Positive
             in
             Ok
               (expr source.span Basic_core.Integer
                  (Basic_core.Unary (core_operator, checked))))
  | Binary (operator, left, right) ->
      let rec constructor_shaped (expression : Syntax_ast.expr) =
        match expression.node with
        | Identifier _ -> true
        | Parenthesized inner -> constructor_shaped inner
        | Integer _ | Boolean _ | String _ | Field_projection _
        | Unary _ | Binary _ -> false
      in
      let check_equality_operands () =
        let check_other ~expected source =
          if constructor_shaped source then
            check_expr resolver environment assigned ~expected source
          else check_expr resolver environment assigned source
        in
        match check_expr resolver environment assigned left with
        | Ok checked_left ->
            (match
               check_other ~expected:checked_left.typ right
             with
             | Ok checked_right -> Ok (checked_left, checked_right)
             | Error error -> Error error)
        | Error left_error
          when constructor_shaped left
               && (left_error.code = undefined_name
                 || left_error.code = ambiguous_constructor) ->
            (match check_expr resolver environment assigned right with
             | Error _ -> Error left_error
             | Ok checked_right ->
                (match
                   check_expr resolver environment assigned
                     ~expected:checked_right.typ left
                 with
                 | Ok checked_left -> Ok (checked_left, checked_right)
                 | Error _ -> Error left_error))
        | Error error -> Error error
      in
      (match
         match operator with
         | Equal | Not_equal -> check_equality_operands ()
         | Multiply | Divide | Add | Subtract | Less | Less_equal | Greater
         | Greater_equal ->
             (match check_expr resolver environment assigned left,
                   check_expr resolver environment assigned right with
              | Error error, _ | _, Error error -> Error error
              | Ok checked_left, Ok checked_right ->
                 Ok (checked_left, checked_right))
       with
       | Error error -> Error error
       | Ok (left, right) ->
           let invalid message =
             error_at source.span invalid_operator
               (Printf.sprintf "%s: %s" (operator_name operator) message)
           in
           (match operator with
            | Add | Subtract | Multiply | Divide ->
                if left.typ = Basic_core.Integer
                   && right.typ = Basic_core.Integer then
                  Ok
                    (expr source.span Basic_core.Integer
                       (Basic_core.Binary
                          (core_binary_operator operator,
                            left, right )))
                else invalid "arithmetic operands must both be Integer"
            | Equal | Not_equal ->
                if same_type left.typ right.typ then
                  Ok
                    (expr source.span Basic_core.Boolean
                       (Basic_core.Binary
                          (core_binary_operator operator,
                            left, right )))
                else
                  error_at source.span type_mismatch
                    (Printf.sprintf
                       "cannot compare %s with %s"
                       (Basic_core.typ_name left.typ)
                       (Basic_core.typ_name right.typ))
            | Less | Less_equal | Greater | Greater_equal ->
                if same_type left.typ right.typ
                   && (left.typ = Basic_core.Integer
                      || left.typ = Basic_core.PosixTime) then
                  Ok
                    (expr source.span Basic_core.Boolean
                       (Basic_core.Binary
                          (core_binary_operator operator,
                            left, right )))
                else invalid
                    "ordering operands must both be Integer or both PosixTime"))

let condition resolver environment assigned source =
  match check_expr resolver environment assigned source with
  | Error error -> Error error
  | Ok checked when checked.typ = Basic_core.Boolean -> Ok checked
  | Ok checked ->
      error_at source.span invalid_condition
        (Printf.sprintf "condition must be Boolean, got %s"
           (Basic_core.typ_name checked.typ))

let statement id span node : Basic_core.statement =
  { id; span; node }

let next_statement id span node = (statement id span node, id + 1)

let immutable_kind = function
  | Basic_core.Parameter -> "parameter"
  | Basic_core.Let -> "LET binding"
  | Basic_core.Const -> "CONST binding"
  | Basic_core.Dim -> ""

let rec check_items resolver environment scope_keys assigned next_id items =
  match items with
  | [] ->
      Ok
        { statements = []; environment; scope_keys; assigned;
          falls_through = true; next_id }
  | item :: rest ->
      (match check_item resolver environment scope_keys assigned next_id item with
       | Error error -> Error error
       | Ok first ->
           if not first.falls_through then
             (match rest with
              | [] -> Ok first
              | next :: _ ->
                  let next_span =
                    match next with
                    | Declaration declaration -> declaration.span
                    | Statement statement -> statement.span
                  in
                  error_at next_span unreachable_statement
                    "unreachable statement after a terminal")
           else
             (match
                check_items resolver first.environment first.scope_keys
                  first.assigned first.next_id rest
              with
              | Error error -> Error error
              | Ok tail ->
                  Ok
                    { statements = first.statements @ tail.statements;
                      environment = tail.environment;
                      scope_keys = tail.scope_keys;
                      assigned = tail.assigned;
                      falls_through = tail.falls_through;
                      next_id = tail.next_id }))

and check_item resolver environment scope_keys assigned next_id = function
  | Declaration declaration ->
      (match declaration.node with
       | Dim (name, type_name) ->
           (match parse_type resolver type_name with
            | Error error -> Error error
            | Ok typ ->
                let binding =
                  { Basic_core.declared_name = name.spelling; typ;
                    kind = Basic_core.Dim; span = declaration.span }
                in
                (match
                   add_binding environment scope_keys assigned binding name.span
                 with
                 | Error error -> Error error
                 | Ok (environment, assigned) ->
                     let node = Basic_core.Declare binding in
                     let checked, next_id =
                       next_statement next_id declaration.span node
                     in
                     Ok
                       { statements = [ checked ]; environment;
                         scope_keys =
                           String_set.add (key name.spelling) scope_keys;
                         assigned; falls_through = true; next_id }))
       | Let (name, source) ->
           check_binding_declaration resolver environment scope_keys assigned next_id
            declaration name source Basic_core.Let
       | Const (name, source) ->
           check_binding_declaration resolver environment scope_keys assigned next_id
            declaration name source Basic_core.Const)
  | Statement source ->
      check_statement resolver environment scope_keys assigned next_id source

and check_binding_declaration resolver environment scope_keys assigned next_id declaration
    name source kind =
           (match check_expr resolver environment assigned source with
            | Error error -> Error error
            | Ok value ->
                let binding =
                  { Basic_core.declared_name = name.spelling; typ = value.typ;
                    kind; span = declaration.span }
                in
                (match
                   add_binding environment scope_keys assigned binding name.span
                 with
                 | Error error -> Error error
                 | Ok (environment, assigned) ->
                     let assigned =
                       String_set.add (key name.spelling) assigned
                     in
                     let checked, next_id =
                       next_statement next_id declaration.span
                         (Basic_core.Bind (binding, value))
                     in
                     Ok
                       { statements = [ checked ]; environment;
                         scope_keys =
                           String_set.add (key name.spelling) scope_keys;
                         assigned;
                         falls_through = true; next_id }))

and check_statement resolver environment scope_keys assigned next_id source =
  match source.node with
  | Require expression ->
      (match condition resolver environment assigned expression with
       | Error error -> Error error
       | Ok expression ->
           let checked, next_id =
             next_statement next_id source.span (Basic_core.Require expression)
           in
           Ok
             { statements = [ checked ]; environment; scope_keys; assigned;
               falls_through = true; next_id })
  | Accept ->
      let checked, next_id =
        next_statement next_id source.span Basic_core.Accept
      in
      Ok
        { statements = [ checked ]; environment; scope_keys; assigned;
          falls_through = false; next_id }
  | Reject message ->
      let checked, next_id =
        next_statement next_id source.span (Basic_core.Reject message)
      in
      Ok
        { statements = [ checked ]; environment; scope_keys; assigned;
          falls_through = false; next_id }
  | Assign (name, source_expression) ->
      (match lookup_assigned_or_declared environment name with
       | Error error -> Error error
       | Ok binding ->
           if binding.Basic_core.kind <> Basic_core.Dim then
             error_at name.span immutable_assignment
               (Printf.sprintf "cannot assign to immutable %s %S"
                  (immutable_kind binding.kind) name.spelling)
           else
             (match
                check_expr resolver environment assigned
                  ~expected:binding.typ source_expression
              with
              | Error error -> Error error
              | Ok value ->
                  if not (same_type binding.typ value.typ) then
                    error_at source_expression.span type_mismatch
                      (Printf.sprintf "assignment to %s requires %s, got %s"
                         binding.declared_name (Basic_core.typ_name binding.typ)
                         (Basic_core.typ_name value.typ))
                  else
                    let checked, next_id =
                      next_statement next_id source.span
                        (Basic_core.Assign (binding, value))
                    in
                    Ok
                      { statements = [ checked ]; environment; scope_keys;
                        assigned =
                          String_set.add (key binding.declared_name) assigned;
                        falls_through = true; next_id }))
  | If (test, then_block, else_block) ->
      (match condition resolver environment assigned test with
       | Error error -> Error error
       | Ok test ->
           let statement_id = next_id in
           let body_next_id = next_id + 1 in
           (match
              check_items resolver environment String_set.empty assigned
                body_next_id then_block.items
            with
            | Error error -> Error error
            | Ok then_flow ->
                (match
                   check_items resolver environment String_set.empty assigned
                     then_flow.next_id
                     else_block.items
                 with
                 | Error error -> Error error
                 | Ok else_flow ->
                let outer = binding_keys environment in
                let then_assigned =
                  String_set.filter (fun name -> String_set.mem name outer)
                    then_flow.assigned
                in
                let else_assigned =
                  String_set.filter (fun name -> String_set.mem name outer)
                    else_flow.assigned
                in
                let falls_through =
                  then_flow.falls_through || else_flow.falls_through
                in
                let merged =
                  match then_flow.falls_through, else_flow.falls_through with
                  | true, true -> String_set.inter then_assigned else_assigned
                  | true, false -> then_assigned
                  | false, true -> else_assigned
                  | false, false -> assigned
                in
                let checked =
                  statement statement_id source.span
                    (Basic_core.If
                       (test, then_flow.statements, else_flow.statements))
                in
                Ok
                  { statements = [ checked ]; environment; scope_keys;
                    assigned = merged; falls_through;
                    next_id = else_flow.next_id })))
  (* SELECT without CASE ELSE deliberately remains fall-through; complete
     enum exhaustiveness analysis is deferred. *)
  | Select (scrutinee, cases, default_arm) ->
      (match check_expr resolver environment assigned scrutinee with
       | Error error -> Error error
       | Ok scrutinee ->
           let statement_id = next_id in
           let body_next_id = next_id + 1 in
           (match
              check_cases resolver environment assigned body_next_id scrutinee
                cases
            with
            | Error error -> Error error
            | Ok (checked_cases, case_flows, next_id) ->
                let default_result =
                  match default_arm with
                  | None -> Ok None
                  | Some arm ->
                      (match
                         check_items resolver environment String_set.empty assigned
                           next_id arm.body.items
                       with
                       | Error error -> Error error
                       | Ok flow -> Ok (Some flow))
                in
                (match default_result with
                 | Error error -> Error error
                 | Ok default_flow ->
                     let flows =
                       case_flows
                       @ (match default_flow with None -> [] | Some flow -> [ flow ])
                     in
                     let continuing =
                       List.filter (fun flow -> flow.falls_through) flows
                     in
                     let assigned_paths =
                       (if default_flow = None then
                          [ keep_visible environment assigned ]
                        else [])
                       @ List.map
                           (fun flow -> keep_visible environment flow.assigned)
                           continuing
                     in
                     let merged =
                       match assigned_paths with
                       | [] -> assigned
                       | first :: rest ->
                           List.fold_left String_set.inter first rest
                     in
                     let falls_through =
                       default_flow = None
                       || List.exists (fun flow -> flow.falls_through) flows
                     in
                     let checked =
                       statement statement_id source.span
                         (Basic_core.Select
                            (scrutinee, checked_cases,
                             Option.map (fun flow -> flow.statements)
                               default_flow))
                     in
                     Ok
                       { statements = [ checked ]; environment; scope_keys;
                         assigned = merged; falls_through;
                         next_id =
                           (match default_flow with
                            | Some flow -> flow.next_id
                            | None -> next_id) })))

and lookup_assigned_or_declared environment (name : Syntax_ast.identifier) =
  match String_map.find_opt (key name.spelling) environment with
  | None ->
      error_at name.span undefined_name
        (Printf.sprintf "undefined name %S" name.spelling)
  | Some binding -> Ok binding

and check_cases resolver environment assigned next_id scrutinee
    (cases : Syntax_ast.case_arm list) =
  let rec loop next_id checked reversed_flows = function
    | [] -> Ok (List.rev checked, List.rev reversed_flows, next_id)
    | (arm : Syntax_ast.case_arm) :: rest ->
        (match
           literal_expr resolver ~expected:scrutinee.typ arm.span arm.pattern
         with
         | Error error -> Error error
         | Ok pattern ->
             if not (same_type pattern.typ scrutinee.typ) then
               error_at arm.span type_mismatch
                 (Printf.sprintf "CASE pattern type %s does not match %s"
                    (Basic_core.typ_name pattern.typ)
                    (Basic_core.typ_name scrutinee.typ))
             else
               (match
                  check_items resolver environment String_set.empty assigned
                    next_id arm.body.items
                with
                | Error error -> Error error
                | Ok flow ->
                    let checked_case =
                      { Basic_core.pattern; body = flow.statements;
                        span = arm.span }
                    in
                    loop flow.next_id (checked_case :: checked)
                      (flow :: reversed_flows) rest))
  in
  loop next_id [] [] cases

let source_validator (program : Syntax_ast.program) =
  match program.validators with
  | _ :: _ -> program.validators
  | [] ->
      [ { name = program.envelope.name; purpose = Spending; parameters = [];
          items = program.items; span = program.span } ]

let check_validator resolver (validator : Syntax_ast.validator) =
  match purpose validator.purpose with
  | Error error -> Error error
  | Ok purpose ->
      let rec parameters environment scope_keys assigned next_id reversed = function
        | [] -> Ok (environment, scope_keys, assigned, next_id, List.rev reversed)
        | parameter :: rest ->
            (match parse_type resolver parameter.type_name with
             | Error error -> Error error
             | Ok typ ->
                 let binding =
                   { Basic_core.declared_name = parameter.name.spelling; typ;
                     kind = Basic_core.Parameter; span = parameter.span }
                 in
                 (match
                    add_binding environment scope_keys assigned binding
                      parameter.name.span
                  with
                  | Error error -> Error error
                  | Ok (environment, assigned) ->
                      parameters environment
                        (String_set.add (key parameter.name.spelling) scope_keys)
                        (String_set.add (key parameter.name.spelling) assigned)
                        next_id (binding :: reversed) rest))
      in
      (match
         parameters String_map.empty String_set.empty String_set.empty 0 []
           validator.parameters
       with
       | Error error -> Error error
       | Ok (environment, _scope_keys, assigned, next_id, parameters) ->
           (match
              check_items resolver environment
                (binding_keys environment) assigned next_id validator.items
            with
            | Error error -> Error error
            | Ok flow ->
                if flow.falls_through then
                  error_at validator.span missing_terminal
                    (Printf.sprintf
                       "validator %S must terminate on every path"
                       validator.name.spelling)
                else
                  Ok
                    { Basic_core.name = validator.name.spelling;
                      purpose; parameters; body = flow.statements;
                      span = validator.span }))

let check program =
  match Basic_type_check.resolve_declarations program.type_declarations with
  | Error error -> Error error
  | Ok resolver ->
      let target =
        match program.target with
        | None -> Ok Basic_core.PlutusV3
        | Some target when
            String.lowercase_ascii target.spelling = "cardano.plutusv3" ->
            Ok Basic_core.PlutusV3
        | Some target ->
            error_at target.span unsupported_surface
              (Printf.sprintf "unsupported target %S" target.spelling)
      in
      (match target with
       | Error error -> Error error
       | Ok target ->
           let validators = source_validator program in
           let rec check_validators names reversed = function
             | [] -> Ok (List.rev reversed)
             | (validator : Syntax_ast.validator) :: rest ->
                 let validator_key = key validator.name.spelling in
                 if String_set.mem validator_key names then
                   error_at validator.name.span duplicate_binding
                     (Printf.sprintf "duplicate validator %S"
                        validator.name.spelling)
                 else
                   (match check_validator resolver validator with
                    | Error error -> Error error
                    | Ok checked ->
                        check_validators
                          (String_set.add validator_key names)
                          (checked :: reversed) rest)
           in
           (match check_validators String_set.empty [] validators with
            | Error error -> Error error
            | Ok validators ->
                Ok
                  { Basic_core.name = program.envelope.name.spelling;
                    target;
                    type_declarations =
                      Basic_type_check.declarations resolver;
                    validators; span = program.span }))

let check_program = check

let check_source ~filename source =
  match Syntax_parser.parse ~filename source with
  | Error error -> Error error
  | Ok program -> check program

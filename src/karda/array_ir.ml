type operation = {
  node : node;
  typ : Typed.typ;
  span : Syntax.span;
}

and node =
  | Constant of Typed.checked_expr
  | Projection of string list
  | Reference of string
  | Let of string * operation
  | Membership_each of operation * operation
  | Bool_to_int_each of operation
  | Sum of operation
  | Greater_equal of operation * operation
  | Require of string * operation

type plan = {
  root : operation;
  operations : operation list;
  checked : Typed.checked_program;
}

let node operation = operation.node
let typ operation = operation.typ
let span operation = operation.span

let make node typ span = { node; typ; span }

let unsupported checked message =
  Error { Typed.code = "KARD-E2213"; span = checked.Typed.source.span; message }

let rec lower_expr (checked : Typed.checked_expr) =
  let span = checked.Typed.source.Syntax.span in
  match checked.form with
  | Typed.Checked_string_literal _
  | Typed.Checked_integer_literal _
  | Typed.Checked_array_literal _ ->
      Ok (make (Constant checked) checked.typ span)
  | Typed.Checked_projection ->
      (match checked.source.node with
       | Syntax.Projection path -> Ok (make (Projection path) checked.typ span)
       | _ -> unsupported checked "projection has no source path")
  | Typed.Checked_name name -> Ok (make (Reference name) checked.typ span)
  | Typed.Checked_int_each value ->
      (match lower_expr value with
       | Error _ as error -> error
       | Ok value -> Ok (make (Bool_to_int_each value) checked.typ span))
  | Typed.Checked_reduction (_, value) ->
      (match lower_expr value with
       | Error _ as error -> error
       | Ok value -> Ok (make (Sum value) checked.typ span))
  | Typed.Checked_membership (left, right) ->
      (match lower_expr left, lower_expr right with
       | Ok left, Ok right ->
           Ok (make (Membership_each (left, right)) checked.typ span)
       | Error error, _ | _, Error error -> Error error)
  | Typed.Checked_greater_equal (left, right) ->
      (match lower_expr left, lower_expr right with
       | Ok left, Ok right ->
           Ok (make (Greater_equal (left, right)) checked.typ span)
       | Error error, _ | _, Error error -> Error error)
  | Typed.Checked_lookup _ ->
      unsupported checked "lookup is not supported in the canonical FC03 plan"

let error code span message = Error { Typed.code; span; message }

let binding_by_name name bindings =
  List.find_opt
    (function
      | Typed.Checked_binding binding ->
          binding.source_binding.node.name.node = name
      | Typed.Checked_require _ -> false)
    bindings

let find_binding name bindings =
  match binding_by_name name bindings with
  | Some (Typed.Checked_binding binding) -> Some binding
  | _ -> None

let lower checked =
  match Typed.validate_checked_plan checked with
  | Error error -> Error error
  | Ok () ->
  let terminal =
    match List.rev checked with
    | Typed.Checked_require require :: _ -> Some require
    | _ -> None
  in
  match terminal with
  | None ->
      error "KARD-E2203"
        { Syntax.start_pos = { line = 1; column = 1 };
          end_pos = { line = 1; column = 1 } }
        "FC03 plan requires exactly one terminal require"
  | Some require ->
      let get name =
        match find_binding name checked with
        | Some binding -> Ok binding
        | None ->
            error "KARD-E2207" require.source_require.span
              (Printf.sprintf "canonical FC03 binding `%s` is missing" name)
      in
      (match get "authorized", get "signed", get "votes", get "count",
             get "enough" with
       | Error e, _, _, _, _ | _, Error e, _, _, _ | _, _, Error e, _, _
       | _, _, _, Error e, _ | _, _, _, _, Error e -> Error e
       | Ok authorized, Ok signed, Ok votes, Ok count, Ok enough ->
           let definitions =
             [ ("authorized", authorized);
               ("signed", signed);
               ("votes", votes);
               ("count", count);
               ("enough", enough) ]
           in
           let rec lower_definitions acc = function
             | [] ->
                 (match lower_expr require.predicate with
                  | Error _ as error -> error
                  | Ok predicate ->
                      let root =
                        make
                          (Require
                             (require.source_require.node.message.node, predicate))
                          require.predicate.typ require.source_require.span
                      in
                      Ok { root; operations = List.rev acc @ [ root ]; checked })
             | (name, binding) :: rest ->
                 (match lower_expr binding.Typed.value with
                  | Error _ as error -> error
                  | Ok body ->
                      let definition =
                        make (Let (name, body)) binding.Typed.value.typ
                          binding.Typed.value.source.span
                      in
                      lower_definitions (definition :: acc) rest)
           in
           lower_definitions [] definitions)

let operations plan = plan.operations
let root plan = plan.root
let checked_program plan = plan.checked

module For_testing = struct
  let make_operation node typ span = make node typ span
  let make_plan ~root ~operations ~checked = { root; operations; checked }
end

let operation_sequence plan =
  List.map
    (fun operation ->
      match operation.node with
      | Let (name, body) ->
          Printf.sprintf "let %s = %s" name
            (match body.node with
             | Constant _ -> "constant"
             | Projection _ -> "projection"
             | Reference _ -> "reference"
             | Let _ -> "let"
             | Membership_each _ -> "membership-each"
             | Bool_to_int_each _ -> "bool-to-int-each"
             | Sum _ -> "sum"
             | Greater_equal _ -> "greater-equal"
             | Require _ -> "require")
      | Constant _ -> "constant"
      | Projection _ -> "projection"
      | Reference _ -> "reference"
      | Membership_each _ -> "membership-each"
      | Bool_to_int_each _ -> "bool-to-int-each"
      | Sum _ -> "sum"
      | Greater_equal _ -> "greater-equal"
      | Require _ -> "require")
    plan.operations

let rec string_of_operation operation =
  let suffix =
    Printf.sprintf " : %s @ %s" (Typed.string_of_type operation.typ)
      (Syntax.string_of_span operation.span)
  in
  match operation.node with
  | Constant _ -> "constant" ^ suffix
  | Projection path -> "projection:" ^ String.concat "." path ^ suffix
  | Reference name -> "reference:" ^ name ^ suffix
  | Let (name, value) ->
      "let " ^ name ^ " = " ^ string_of_operation value ^ suffix
  | Membership_each (left, right) ->
      "membership-each(" ^ string_of_operation left ^ ","
      ^ string_of_operation right ^ ")" ^ suffix
  | Bool_to_int_each value ->
      "bool-to-int-each(" ^ string_of_operation value ^ ")" ^ suffix
  | Sum value -> "sum(" ^ string_of_operation value ^ ")" ^ suffix
  | Greater_equal (left, right) ->
      "greater-equal(" ^ string_of_operation left ^ ","
      ^ string_of_operation right ^ ")" ^ suffix
  | Require (message, predicate) ->
      "require[" ^ message ^ "](" ^ string_of_operation predicate ^ ")" ^ suffix

let ir_error operation code message =
  Error { Reference.code; span = operation.span; message }

let checked_leaf plan operation =
  match operation.node with
  | Constant checked -> Some checked
  | Projection path ->
      Some { Typed.source = { Syntax.node = Syntax.Projection path;
                              span = operation.span };
             typ = operation.typ; form = Typed.Checked_projection }
  | Reference name ->
      (match List.find_opt
               (function
                | Typed.Checked_binding binding ->
                    binding.source_binding.node.name.node = name
                | Typed.Checked_require _ -> false)
               plan.checked with
       | Some (Typed.Checked_binding binding) ->
           Some { Typed.source = { binding.value.source with
                                   Syntax.node = Syntax.Name name };
                  typ = operation.typ; form = Typed.Checked_name name }
       | _ -> None)
  | _ -> None

let evaluate environment plan =
  let rec eval_value local operation =
    match operation.node with
    | Constant _
    | Projection _
    | Reference _ ->
        (match checked_leaf plan operation with
         | Some checked ->
             (match Reference.eval_checked_expr local checked with
              | Error _ as error -> error
              | Ok value -> Ok (value, local))
         | None -> ir_error operation "KARD-E2213" "missing checked IR leaf")
    | Let (name, body) ->
        (match eval_value local body with
         | Error _ as error -> error
         | Ok (value, _) ->
             (match Reference.add local ~path:[ name ] value with
              | Error error -> Error error
              | Ok extended -> Ok (value, extended)))
    | Membership_each (left, right) ->
        (match eval_value local left, eval_value local right with
         | Error error, _ | _, Error error -> Error error
         | Ok (Reference.Scalar (Reference.String needle), _),
           Ok (Reference.Array haystack, extended) ->
             let member = function
               | Reference.Payment_key_hash hash ->
                   String.equal needle
                     (Cabol_kernel.Types.Pub_key_hash.to_string hash)
               | _ -> false
             in
             Ok (Reference.Scalar (Reference.Boolean
                     (List.exists member haystack.payload)), extended)
         | Ok (Reference.Array needles, _), Ok (Reference.Array haystack, _) ->
             let member needle =
               List.exists
                 (fun candidate ->
                   match needle, candidate with
                   | Reference.String needle, Reference.Payment_key_hash hash ->
                       String.equal needle
                         (Cabol_kernel.Types.Pub_key_hash.to_string hash)
                   | _ -> false)
                 haystack.payload
             in
             Ok (Reference.Array
                   { element = Typed.Boolean; axis = needles.axis;
                     bound = needles.bound;
                     payload = List.map (fun value -> Reference.Boolean (member value))
                         needles.payload }, local)
         | Ok (left, _), Ok (right, _) ->
             ir_error operation "KARD-E2003"
               (Printf.sprintf "membership got %s and %s"
                  (Reference.string_of_runtime left)
                  (Reference.string_of_runtime right)))
    | Bool_to_int_each operand ->
        (match eval_value local operand with
         | Error _ as error -> error
         | Ok (Reference.Array array, extended) ->
             let rec convert acc = function
               | [] -> Ok (List.rev acc)
               | Reference.Boolean value :: rest ->
                   convert (Reference.Integer (if value then Z.one else Z.zero) :: acc) rest
               | malformed :: _ ->
                   ir_error operand "KARD-E2103"
                     (Printf.sprintf "int' runtime payload contains %s instead of Boolean"
                        (Reference.string_of_scalar malformed))
             in
             (match convert [] array.payload with
              | Error _ as error -> error
              | Ok payload ->
                  Ok (Reference.Array { array with element = Typed.Integer; payload },
                      extended))
         | Ok (runtime, _) ->
             ir_error operand "KARD-E2102"
               (Printf.sprintf "int' operand got %s"
                  (Reference.string_of_runtime runtime)))
    | Sum operand ->
        (match eval_value local operand with
         | Error _ as error -> error
         | Ok (Reference.Array array, extended) ->
             let valid, total =
               List.fold_left
                 (fun (valid, total) -> function
                  | Reference.Integer value -> (valid, Z.add total value)
                  | _ -> (false, total))
                 (true, Z.zero) array.payload
             in
             if valid then Ok (Reference.Scalar (Reference.Integer total), extended)
             else ir_error operand "KARD-E2103" "sum runtime payload contains non-integer"
         | Ok (runtime, _) ->
             ir_error operand "KARD-E2102"
               (Printf.sprintf "integer reduction got %s"
                  (Reference.string_of_runtime runtime)))
    | Greater_equal (left, right) ->
        (match eval_value local left, eval_value local right with
         | Error error, _ | _, Error error -> Error error
         | Ok (Reference.Scalar (Reference.Integer left), _),
           Ok (Reference.Scalar (Reference.Integer right), extended) ->
             Ok (Reference.Scalar (Reference.Boolean (Z.geq left right)), extended)
         | Ok (left, _), Ok (right, _) ->
             ir_error operation "KARD-E2013"
               (Printf.sprintf "comparison got %s and %s"
                  (Reference.string_of_runtime left)
                  (Reference.string_of_runtime right)))
    | Require _ ->
        ir_error operation "KARD-E2213" "require is only valid at the plan root"
  in
  let rec loop local bindings = function
    | [] -> Ok { Reference.bindings = List.rev bindings; decision = Reference.Accepted }
    | operation :: rest ->
        (match operation.node with
         | Let (name, _) ->
             (match eval_value local operation with
              | Error _ as error -> error
              | Ok (value, extended) ->
                  loop extended
                    ({ Reference.name = name; value } :: bindings) rest)
         | Require (message, predicate) ->
             (match eval_value local predicate with
              | Error _ as error -> error
              | Ok (Reference.Scalar (Reference.Boolean true), _) ->
                  if rest = [] then
                    Ok { Reference.bindings = List.rev bindings;
                         decision = Reference.Accepted }
                  else ir_error operation "KARD-E2205"
                    "require must be the terminal operation"
              | Ok (Reference.Scalar (Reference.Boolean false), _) ->
                  if rest = [] then
                    Ok { Reference.bindings = List.rev bindings;
                         decision = Reference.Rejected
                           { message; span = operation.span } }
                  else ir_error operation "KARD-E2205"
                    "require must be the terminal operation"
              | Ok (runtime, _) ->
                  ir_error operation "KARD-E2206"
                    (Printf.sprintf "require predicate evaluated to %s"
                       (Reference.string_of_runtime runtime)))
         | _ -> ir_error operation "KARD-E2213" "invalid top-level IR operation")
  in
  loop environment [] plan.operations

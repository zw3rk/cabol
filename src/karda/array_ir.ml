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
  | Credential_each of operation
  | Lovelace_of of operation
  | Equality_each of operation * operation
  | Equality of operation * operation
  | Mask_where of operation * operation
  | Bool_to_int_each of operation
  | Sum of operation
  | Greater_equal of operation * operation
  | Greater_than of operation * operation
      (** Strict-after; produced only from [Checked_greater_than] (a value
          view operand) and consumed only by the value-view route. *)
  | Arith of Typed.arith * operation * operation
      (** WO-M-K integer-width arithmetic ([Mul] / [Div] / [Mod]). Lowered
          only by the value-view route inside require comparisons (the host
          evaluator below runs the same truncating semantics for teaching
          evaluation); the minting-array fusion refuses it with its own
          idiom diagnostic. *)
  | Value_view of Typed.resolved_view
      (** A checked TxInfo value view. Lowered only by the value-view route;
          the host IR evaluator refuses it. *)
  | Param of string
      (** KRD-29: a declared script parameter (its [params:`name] block).
          Lowered only by the value-view route, as the program's LEADING
          entry binder: the compile-time sidecar application (SUB-PARAM-1)
          substitutes it with the deployment Data and the comparison reads
          it through unIData. Never a source literal — the route refuses a
          parameter that no sidecar declared-unvalued audit carries. *)
  | Boolean_and of operation * operation
  | Boolean_or of operation * operation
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
  | Typed.Checked_credential_each value ->
      (match lower_expr value with
       | Error _ as error -> error
       | Ok value -> Ok (make (Credential_each value) checked.typ span))
  | Typed.Checked_lovelace_of value ->
      (match lower_expr value with
       | Error _ as error -> error
       | Ok value -> Ok (make (Lovelace_of value) checked.typ span))
  | Typed.Checked_sha256_of _ ->
      (* Recognised and typed, but not lowered through the generic array IR.
         The only route that uses it -- the family redeemer policy -- is
         recognised whole at the surface and dispatched to the shared
         Residual_sc_pred builder, so it never reaches here. Erroring is
         honest; adding a half-supported IR operation would not be. *)
      Error
        { code = "KARD-E2016"; span;
          message = "sha256' is not lowered by the generic array route" }
  | Typed.Checked_equality_each (left, right) ->
      (match lower_expr left, lower_expr right with
       | Ok left, Ok right -> Ok (make (Equality_each (left, right)) checked.typ span)
       | Error error, _ | _, Error error -> Error error)
  | Typed.Checked_equality (left, right) ->
      (match lower_expr left, lower_expr right with
       | Ok left, Ok right -> Ok (make (Equality (left, right)) checked.typ span)
       | Error error, _ | _, Error error -> Error error)
  | Typed.Checked_mask_where (source, mask) ->
      (match lower_expr source, lower_expr mask with
       | Ok source, Ok mask -> Ok (make (Mask_where (source, mask)) checked.typ span)
       | Error error, _ | _, Error error -> Error error)
  | Typed.Checked_reduction (Syntax.Sum, value) ->
      (match lower_expr value with
       | Error _ as error -> error
       | Ok value -> Ok (make (Sum value) checked.typ span))
  | Typed.Checked_reduction ((Syntax.All | Syntax.Any), _) ->
      unsupported checked "Boolean reductions are not supported by the canonical Array IR"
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
  | Typed.Checked_greater_than (left, right) ->
      (match lower_expr left, lower_expr right with
       | Ok left, Ok right ->
           Ok (make (Greater_than (left, right)) checked.typ span)
       | Error error, _ | _, Error error -> Error error)
  | Typed.Checked_arith (op, left, right) ->
      (match lower_expr left, lower_expr right with
       | Ok left, Ok right ->
           Ok (make (Arith (op, left, right)) checked.typ span)
       | Error error, _ | _, Error error -> Error error)
  | Typed.Checked_value_view resolved ->
      (* Carried into the IR for the value-view route; every other route
         refuses it in {!audit_lowerable} before reaching here. *)
      Ok (make (Value_view resolved) checked.typ span)
  | Typed.Checked_param name ->
      (* KRD-29: the parameter rides to the value-view route as the entry
         binder it becomes; the fuse layer emits the unIData read. *)
      Ok (make (Param name) checked.typ span)
  | Typed.Checked_boolean_and (left, right) ->
      (match lower_expr left, lower_expr right with
       | Ok left, Ok right ->
           Ok (make (Boolean_and (left, right)) checked.typ span)
       | Error error, _ | _, Error error -> Error error)
  | Typed.Checked_boolean_or (left, right) ->
      (match lower_expr left, lower_expr right with
       | Ok left, Ok right -> Ok (make (Boolean_or (left, right)) checked.typ span)
       | Error error, _ | _, Error error -> Error error)
  | Typed.Checked_lookup _ ->
      unsupported checked "lookup is not supported in the canonical FC03 plan"

(* M36: the [lower_expr] arms above for Boolean reductions, [lookup], and
   [sha256'] are a late backstop. Callers must run {!audit_lowerable} first
   (wired into {!Array_live_impl.classify_program_staged}) so a parsed but
   unlowerable form is refused with a precise, named KARD-E2219 diagnostic
   before any lowering work starts — never as a late E2213 from the
   lowerer. *)

(** [not_lowerable checked what use] — the named M36 refusal. *)
let not_lowerable checked what use =
  Error
    { Typed.code = "KARD-E2219";
      Typed.span = checked.Typed.source.span;
      Typed.message =
        Printf.sprintf "%s is parsed but not lowerable on the canonical array route; %s"
          what use }

let rec audit_expr (checked : Typed.checked_expr) : (unit, Typed.error) result =
  match checked.Typed.form with
  | Typed.Checked_reduction (Syntax.All, _) ->
      not_lowerable checked "boolean reduction `&/`"
        "use a sum `+/` over `int'` with a comparison (all: total = row count)"
  | Typed.Checked_reduction (Syntax.Any, _) ->
      not_lowerable checked "boolean reduction `|/`"
        "use a sum `+/` over `int'` with a comparison (any: total > 0)"
  | Typed.Checked_lookup _ ->
      not_lowerable checked "lookup[...]"
        "use membership `in` or a `where` mask to select rows"
  | Typed.Checked_greater_than _ ->
      not_lowerable checked "strict `>` over a checked view"
        "the value-view route lowers it; this route has no strict-after view idiom"
  | Typed.Checked_value_view _ ->
      not_lowerable checked "tx[...] value views"
        "compile through the value-view route (a require whose predicate compares a view with a literal)"
  | Typed.Checked_param _ ->
      not_lowerable checked "a declared script parameter"
        "compile through the value-view route (`karda compile --params <sidecar>`)"
  | Typed.Checked_int_each value
  | Typed.Checked_credential_each value
  | Typed.Checked_lovelace_of value
  | Typed.Checked_sha256_of value
  | Typed.Checked_reduction (_, value) -> audit_expr value
  | Typed.Checked_array_literal values ->
      let rec loop = function
        | [] -> Ok ()
        | value :: rest -> (
            match audit_expr value with
            | Error _ as error -> error
            | Ok () -> loop rest)
      in
      loop values
  | Typed.Checked_equality_each (left, right)
  | Typed.Checked_equality (left, right)
  | Typed.Checked_mask_where (left, right)
  | Typed.Checked_membership (left, right)
  | Typed.Checked_greater_equal (left, right)
  | Typed.Checked_arith (_, left, right)
  | Typed.Checked_boolean_and (left, right)
  | Typed.Checked_boolean_or (left, right) -> (
      match audit_expr left with
      | Error _ as error -> error
      | Ok () -> audit_expr right)
  | Typed.Checked_string_literal _
  | Typed.Checked_integer_literal _
  | Typed.Checked_name _
  | Typed.Checked_projection -> Ok ()

(** [audit_lowerable checked] refuses — before any lowering — every parsed
    form this IR cannot lower, with a precise "not lowerable, use X"
    diagnostic at the form's own span (M36). *)
let audit_lowerable (checked : Typed.checked_program) :
    (unit, Typed.error) result =
      let rec loop = function
        | [] -> Ok ()
        | statement :: rest -> (
            let audit_expr_result =
              match statement with
              | Typed.Checked_binding binding -> audit_expr binding.Typed.value
              | Typed.Checked_require require -> audit_expr require.Typed.predicate
              | Typed.Checked_require_always_accept _ -> Ok ()
              | Typed.Checked_params _ -> Ok ()
            in
            match audit_expr_result with
            | Error _ as error -> error
            | Ok () -> loop rest)
      in
      loop checked

let error code span message = Error { Typed.code; span; message }

let binding_by_name name bindings =
  List.find_opt
    (function
      | Typed.Checked_binding binding ->
          binding.source_binding.node.name.node = name
      | Typed.Checked_require _
      | Typed.Checked_require_always_accept _
      | Typed.Checked_params _ -> false)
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

let lower_output_mask checked =
  match Output_mask.validate_checked_plan checked with
  | Error error -> Error error
  | Ok () ->
      let names = [ "credentials"; "matches"; "selected"; "paid" ] in
      let rec get = function
        | [] -> Ok []
        | name :: rest ->
           (match find_binding name checked with
            | None ->
                error "KARD-E2310"
                  { Syntax.start_pos = { line = 1; column = 1 };
                    end_pos = { line = 1; column = 1 } }
                  "output mask binding is missing"
            | Some binding ->
                (match lower_expr binding.value with
                 | Error _ as e -> e
                 | Ok body ->
                     (match get rest with
                      | Error _ as e -> e
                      | Ok tail ->
                          Ok (make (Let (name, body)) binding.value.typ
                                binding.value.source.span :: tail))))
      in
      (match get names with
       | Error _ as e -> e
       | Ok operations ->
           match List.rev operations with
           | root :: _ -> Ok { root; operations; checked }
           | [] -> error "KARD-E2310"
                   { Syntax.start_pos = { line = 1; column = 1 };
                     end_pos = { line = 1; column = 1 } }
                   "output mask plan is empty")

(** Lower any checked program: every binding becomes a [Let], in source order,
    and the single terminal [require] becomes the plan root. No canonical
    binding-name list — unlike {!lower} (FC03) and {!lower_output_mask}.

    Calls {!Typed.validate_checked_program_layout} (not the FC03-specific
    {!Typed.validate_checked_plan}) so missing / multiple / non-terminal
    require refusals keep their located codes without inspecting names. *)
let lower_program (checked : Typed.checked_program) =
  match Typed.validate_checked_program_layout checked with
  | Error error -> Error error
  | Ok () -> (
      match List.rev checked with
      | Typed.Checked_require require :: prefix_rev ->
          let bindings =
            List.filter_map
              (function
                | Typed.Checked_binding binding -> Some binding
                | Typed.Checked_require _
                | Typed.Checked_require_always_accept _
                | Typed.Checked_params _ -> None)
              (List.rev prefix_rev)
          in
          let rec lower_definitions acc = function
            | [] -> (
                match lower_expr require.predicate with
                | Error _ as e -> e
                | Ok predicate ->
                    let root =
                      make
                        (Require
                           ( require.source_require.node.message.node,
                             predicate ))
                        require.predicate.typ require.source_require.span
                    in
                    Ok
                      {
                        root;
                        operations = List.rev acc @ [ root ];
                        checked;
                      })
            | binding :: rest -> (
                match lower_expr binding.Typed.value with
                | Error _ as e -> e
                | Ok body ->
                    let definition =
                      make
                        (Let (binding.source_binding.node.name.node, body))
                        binding.Typed.value.typ
                        binding.Typed.value.source.span
                    in
                    lower_definitions (definition :: acc) rest)
          in
          lower_definitions [] bindings
      | _ ->
          error "KARD-E2203"
            { Syntax.start_pos = { line = 1; column = 1 };
              end_pos = { line = 1; column = 1 } }
            "array program requires exactly one terminal require")

let lower_checked_expr (checked : Typed.checked_expr) = lower_expr checked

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
             | Credential_each _ -> "credential-each"
             | Lovelace_of _ -> "lovelace-of"
             | Equality_each _ -> "equality-each"
             | Equality _ -> "equality"
             | Mask_where _ -> "mask-where"
             | Bool_to_int_each _ -> "bool-to-int-each"
             | Sum _ -> "sum"
             | Greater_equal _ -> "greater-equal"
             | Greater_than _ -> "greater-than"
             | Arith (Typed.Mul, _, _) -> "mul"
             | Arith (Typed.Div, _, _) -> "div"
             | Arith (Typed.Mod, _, _) -> "mod"
             | Value_view _ -> "value-view"
             | Param _ -> "param"
             | Boolean_and _ -> "boolean-and"
             | Boolean_or _ -> "boolean-or"
             | Require _ -> "require")
      | Constant _ -> "constant"
      | Projection _ -> "projection"
      | Reference _ -> "reference"
      | Membership_each _ -> "membership-each"
      | Credential_each _ -> "credential-each"
      | Lovelace_of _ -> "lovelace-of"
      | Equality_each _ -> "equality-each"
      | Equality _ -> "equality"
      | Mask_where _ -> "mask-where"
      | Bool_to_int_each _ -> "bool-to-int-each"
      | Sum _ -> "sum"
      | Greater_equal _ -> "greater-equal"
      | Greater_than _ -> "greater-than"
      | Arith (Typed.Mul, _, _) -> "mul"
      | Arith (Typed.Div, _, _) -> "div"
      | Arith (Typed.Mod, _, _) -> "mod"
      | Value_view _ -> "value-view"
      | Param _ -> "param"
      | Boolean_and _ -> "boolean-and"
      | Boolean_or _ -> "boolean-or"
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
  | Credential_each value -> "credential-each(" ^ string_of_operation value ^ ")" ^ suffix
  | Lovelace_of value -> "lovelace-of(" ^ string_of_operation value ^ ")" ^ suffix
  | Equality_each (left, right) ->
      "equality-each(" ^ string_of_operation left ^ ","
      ^ string_of_operation right ^ ")" ^ suffix
  | Equality (left, right) ->
      "equality(" ^ string_of_operation left ^ ","
      ^ string_of_operation right ^ ")" ^ suffix
  | Mask_where (source, mask) ->
      "mask-where(" ^ string_of_operation source ^ ","
      ^ string_of_operation mask ^ ")" ^ suffix
  | Bool_to_int_each value ->
      "bool-to-int-each(" ^ string_of_operation value ^ ")" ^ suffix
  | Sum value -> "sum(" ^ string_of_operation value ^ ")" ^ suffix
  | Greater_equal (left, right) ->
      "greater-equal(" ^ string_of_operation left ^ ","
      ^ string_of_operation right ^ ")" ^ suffix
  | Greater_than (left, right) ->
      "greater-than(" ^ string_of_operation left ^ ","
      ^ string_of_operation right ^ ")" ^ suffix
  | Arith (op, left, right) ->
      (match op with
       | Typed.Mul -> "mul("
       | Typed.Div -> "div("
       | Typed.Mod -> "mod(")
      ^ string_of_operation left ^ ","
      ^ string_of_operation right ^ ")" ^ suffix
  | Value_view _ -> "value-view" ^ suffix
  | Param name -> "param:" ^ name ^ suffix
  | Boolean_and (left, right) ->
      "boolean-and(" ^ string_of_operation left ^ ","
      ^ string_of_operation right ^ ")" ^ suffix
  | Boolean_or (left, right) ->
      "boolean-or(" ^ string_of_operation left ^ ","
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
                | Typed.Checked_require _
                | Typed.Checked_require_always_accept _
                | Typed.Checked_params _ -> false)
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
         | Ok (Reference.Scalar (Reference.Payment_key_hash needle), _),
           Ok (Reference.Array haystack, extended) ->
             let member = function
               | Reference.Payment_key_hash hash ->
                   Cabol_kernel.Types.Pub_key_hash.equal needle hash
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
             (match operand.typ with
              | Typed.Array (Typed.Integer, _)
              | Typed.Shaped_array (Typed.Integer, _) ->
                  let rec sum total = function
                    | [] -> Ok total
                    | Reference.Integer value :: rest -> sum (Z.add total value) rest
                    | _ -> ir_error operand "KARD-E2103"
                             "sum runtime payload contains non-integer"
                  in
                  (match sum Z.zero array.payload with
                   | Error _ as error -> error
                   | Ok total ->
                       Ok (Reference.Scalar (Reference.Integer total), extended))
              | Typed.Array (Typed.Value, _)
              | Typed.Shaped_array (Typed.Value, _) ->
                  let rec sum total = function
                    | [] -> Ok total
                    | Reference.Value value :: rest ->
                        sum (Cabol_kernel.Value.add total value) rest
                    | _ -> ir_error operand "KARD-E2103"
                             "sum runtime payload contains non-Value"
                  in
                  (match sum Cabol_kernel.Value.zero array.payload with
                   | Error _ as error -> error
                   | Ok total ->
                       Ok (Reference.Scalar (Reference.Value total), extended))
              | _ -> ir_error operand "KARD-E2102" "sum operand is not a bounded array")
         | Ok (runtime, _) ->
             ir_error operand "KARD-E2102"
               (Printf.sprintf "integer reduction got %s"
                  (Reference.string_of_runtime runtime)))
    | Lovelace_of operand ->
        (match eval_value local operand with
         | Error _ as error -> error
         | Ok (Reference.Scalar (Reference.Value value), extended) ->
             Ok (Reference.Scalar
                   (Reference.Lovelace (Cabol_kernel.Value.lovelace value)), extended)
         | Ok (Reference.Scalar runtime, _) ->
             ir_error operand "KARD-E2103"
               (Printf.sprintf "lovelace' operand got %s"
                  (Reference.string_of_scalar runtime))
         | Ok (runtime, _) ->
             ir_error operand "KARD-E2102"
               (Printf.sprintf "lovelace' operand got %s"
                  (Reference.string_of_runtime runtime)))
    | Greater_equal (left, right) ->
        (match eval_value local left, eval_value local right with
         | Error error, _ | _, Error error -> Error error
         | Ok (Reference.Scalar (Reference.Integer left), _),
           Ok (Reference.Scalar (Reference.Integer right), extended) ->
             Ok (Reference.Scalar (Reference.Boolean (Z.geq left right)), extended)
         | Ok (Reference.Scalar (Reference.Lovelace left), _),
           Ok (Reference.Scalar (Reference.Lovelace right), extended) ->
             Ok (Reference.Scalar
                   (Reference.Boolean
                      (Cabol_kernel.Types.Lovelace.compare left right >= 0)), extended)
         | Ok (Reference.Scalar (Reference.Posix_time left), _),
           Ok (Reference.Scalar (Reference.Posix_time right), extended) ->
             Ok (Reference.Scalar
                   (Reference.Boolean
                      (Cabol_kernel.Types.Posix_time.compare left right >= 0)), extended)
         | Ok (left, _), Ok (right, _) ->
             ir_error operation "KARD-E2013"
               (Printf.sprintf "comparison got %s and %s"
                  (Reference.string_of_runtime left)
                  (Reference.string_of_runtime right)))
    | Greater_than (left, right) ->
        (match eval_value local left, eval_value local right with
         | Error error, _ | _, Error error -> Error error
         | Ok (Reference.Scalar (Reference.Integer left), _),
           Ok (Reference.Scalar (Reference.Integer right), extended) ->
             Ok (Reference.Scalar (Reference.Boolean (Z.gt left right)), extended)
         | Ok (Reference.Scalar (Reference.Lovelace left), _),
           Ok (Reference.Scalar (Reference.Lovelace right), extended) ->
             Ok (Reference.Scalar
                   (Reference.Boolean
                      (Cabol_kernel.Types.Lovelace.compare left right > 0)), extended)
         | Ok (Reference.Scalar (Reference.Posix_time left), _),
           Ok (Reference.Scalar (Reference.Posix_time right), extended) ->
             Ok (Reference.Scalar
                   (Reference.Boolean
                      (Cabol_kernel.Types.Posix_time.compare left right > 0)), extended)
         | Ok (left, _), Ok (right, _) ->
             ir_error operation "KARD-E2013"
               (Printf.sprintf "comparison got %s and %s"
                  (Reference.string_of_runtime left)
                  (Reference.string_of_runtime right)))
    | Arith (op, left, right) ->
        (* WO-M-K host semantics — the same truncating pair the UPLC
           residual uses: `/` is [quotientInteger] (zarith [Z.div],
           truncates toward zero), `mod` is [remainderInteger] (zarith
           [Z.rem], sign of the dividend), so
           [(a / b) * b + a mod b = a] for every sign combination. A zero
           divisor is a fail-closed runtime rejection, never a default. *)
        let arith_z a b =
          match op with
          | Typed.Mul -> Ok (Z.mul a b)
          | Typed.Div ->
              if Z.sign b = 0 then
                Error "arithmetic: division by zero at runtime (fail-closed)"
              else Ok (Z.div a b)
          | Typed.Mod ->
              if Z.sign b = 0 then
                Error "arithmetic: modulo by zero at runtime (fail-closed)"
              else Ok (Z.rem a b)
        in
        let width_of = function
          | Reference.Integer value -> Some (`Integer, value)
          | Reference.Lovelace value ->
              Some (`Lovelace, Cabol_kernel.Types.Lovelace.to_z value)
          | _ -> None
        in
        (match eval_value local left, eval_value local right with
         | Error error, _ | _, Error error -> Error error
         | Ok (Reference.Scalar left_value, extended),
           Ok (Reference.Scalar right_value, _) -> (
             match width_of left_value, width_of right_value with
             | Some (kind, a), Some (`Integer, b)
               when kind = `Integer || kind = `Lovelace -> (
                 match arith_z a b with
                 | Error message -> ir_error operation "KARD-E2108" message
                 | Ok value ->
                     Ok
                       (Reference.Scalar
                          (match kind with
                           | `Integer -> Reference.Integer value
                           | `Lovelace ->
                               Reference.Lovelace
                                 (Cabol_kernel.Types.Lovelace.of_z value)),
                        extended))
             | Some (`Integer, a), Some (`Lovelace, b) when op = Typed.Mul ->
                 Ok
                   (Reference.Scalar
                      (Reference.Lovelace
                         (Cabol_kernel.Types.Lovelace.of_z (Z.mul a b))),
                    extended)
             | _ ->
                 ir_error operation "KARD-E2030"
                   (Printf.sprintf "arithmetic got %s and %s"
                      (Reference.string_of_scalar left_value)
                      (Reference.string_of_scalar right_value)))
         | Ok (left, _), Ok (right, _) ->
             ir_error operation "KARD-E2030"
               (Printf.sprintf "arithmetic got %s and %s"
                  (Reference.string_of_runtime left)
                  (Reference.string_of_runtime right)))
    | Value_view _ ->
        ir_error operation "KARD-E2213"
          "value views are lowered by the value-view route, not evaluated on the host IR"
    | Param _ ->
        ir_error operation "KARD-E2213"
          "declared script parameters are lowered by the value-view route (the sidecar substitutes them at compile time), not evaluated on the host IR"
    | Equality (left, right) ->
        (match eval_value local left, eval_value local right with
         | Error error, _ | _, Error error -> Error error
         | Ok (Reference.Scalar left, _),
           Ok (Reference.Scalar right, extended) ->
             Ok (Reference.Scalar
                   (Reference.Boolean (Reference.scalar_equal left right)), extended)
         | Ok (left, _), Ok (right, _) ->
             ir_error operation "KARD-E2304"
               (Printf.sprintf "equality got %s and %s"
                  (Reference.string_of_runtime left)
                  (Reference.string_of_runtime right)))
    | Boolean_and (left, right) ->
        (match eval_value local left with
         | Error _ as error -> error
         | Ok (Reference.Scalar (Reference.Boolean false), extended) ->
             Ok (Reference.Scalar (Reference.Boolean false), extended)
         | Ok (Reference.Scalar (Reference.Boolean true), extended) ->
             (match eval_value extended right with
              | Error _ as error -> error
              | Ok (Reference.Scalar (Reference.Boolean value), final) ->
                  Ok (Reference.Scalar (Reference.Boolean value), final)
              | Ok (runtime, _) ->
                  ir_error right "KARD-E2016"
                    (Printf.sprintf "conjunction right operand got %s"
                       (Reference.string_of_runtime runtime)))
         | Ok (runtime, _) ->
               ir_error left "KARD-E2016"
               (Printf.sprintf "conjunction left operand got %s"
                  (Reference.string_of_runtime runtime)))
    | Boolean_or (left, right) ->
        (match eval_value local left with
         | Error _ as error -> error
         | Ok (Reference.Scalar (Reference.Boolean true), extended) ->
             Ok (Reference.Scalar (Reference.Boolean true), extended)
         | Ok (Reference.Scalar (Reference.Boolean false), extended) ->
             (match eval_value extended right with
              | Error _ as error -> error
              | Ok (Reference.Scalar (Reference.Boolean value), final) ->
                  Ok (Reference.Scalar (Reference.Boolean value), final)
              | Ok (runtime, _) ->
                  ir_error right "KARD-E2017"
                    (Printf.sprintf "disjunction right operand got %s"
                       (Reference.string_of_runtime runtime)))
         | Ok (runtime, _) ->
             ir_error left "KARD-E2017"
               (Printf.sprintf "disjunction left operand got %s"
                  (Reference.string_of_runtime runtime)))
    | Credential_each operand ->
        (match eval_value local operand with
         | Error _ as error -> error
         | Ok (Reference.Array array, extended) ->
             let address_output =
               array.element = Typed.Address
               && array.axis = Typed.Output
               && List.for_all
                    (fun value ->
                       match value with Reference.Address _ -> true | _ -> false)
                    array.payload
             in
             let bound_ok =
               match operand.typ with
               | Typed.Array (Typed.Address, Typed.Output) ->
                   array.bound = Typed.Unbounded
               | Typed.Shaped_array (Typed.Address, shape) ->
                   array.bound = shape.bound
               | _ -> false
             in
             if not (address_output && bound_ok) then
               ir_error operand "KARD-E2103"
                 "credential' runtime payload does not match Address[output]"
             else
               let rec collect acc = function
                 | [] -> Ok (List.rev acc)
                 | Reference.Address address :: rest ->
                     let credential =
                       match address.Cabol_kernel.Credential.payment with
                       | Cabol_kernel.Credential.PubKey hash ->
                           Some (Reference.Payment_key_hash hash)
                       | Cabol_kernel.Credential.Script _ -> None
                     in
                     collect (credential :: acc) rest
                 | _ ->
                     ir_error operand "KARD-E2103"
                       "credential' runtime payload contains a malformed Address cell"
               in
               (match collect [] array.payload with
                | Error _ as error -> error
                | Ok payload ->
                    Ok (Reference.Option_array
                         { element = Typed.Payment_key_hash; axis = array.axis;
                           bound = array.bound; payload }, extended))
         | Ok (runtime, _) ->
             ir_error operand "KARD-E2301"
               (Printf.sprintf "credential' operand got %s"
                 (Reference.string_of_runtime runtime)))
    | Equality_each (left, right) ->
        (match eval_value local left, eval_value local right with
         | Error error, _ | _, Error error -> Error error
         | Ok (Reference.Option_array vector, _),
           Ok (Reference.Scalar scalar, extended) ->
             let equal = function
               | None -> false
               | Some value -> Reference.scalar_equal value scalar
             in
             Ok (Reference.Array
                  { element = Typed.Boolean; axis = vector.axis;
                    bound = vector.bound;
                    payload = List.map (fun value -> Reference.Boolean (equal value))
                      vector.payload }, extended)
         | Ok (Reference.Array vector, _), Ok (Reference.Scalar scalar, extended) ->
             Ok (Reference.Array
                  { element = Typed.Boolean; axis = vector.axis;
                    bound = vector.bound;
                    payload = List.map
                      (fun value -> Reference.Boolean
                         (Reference.scalar_equal value scalar)) vector.payload },
                extended)
         | Ok (left, _), Ok (right, _) ->
             ir_error operation "KARD-E2304"
               (Printf.sprintf "equality got %s and %s"
                 (Reference.string_of_runtime left)
                 (Reference.string_of_runtime right)))
    | Mask_where (source, mask) ->
        (match eval_value local source, eval_value local mask with
         | Error error, _ | _, Error error -> Error error
         | Ok (Reference.Array source_array, _),
           Ok (Reference.Array mask_array, extended) ->
             let payload_ok expected_element (array : Reference.array) =
               List.for_all
                 (fun value ->
                    match expected_element, value with
                    | Typed.Value, Reference.Value _
                    | Typed.Integer, Reference.Integer _
                    | Typed.Boolean, Reference.Boolean _ -> true
                    | _ -> false)
                 array.payload
             in
             let valid_shape operation expected_element expected_axis
                 (array : Reference.array) =
               match operation.typ with
               | Typed.Array (element, axis) ->
                   element = expected_element
                   && axis = expected_axis
                   && array.element = expected_element
                   && array.axis = expected_axis
                   && array.bound = Typed.Unbounded
                   && payload_ok expected_element array
               | Typed.Shaped_array (element, shape) ->
                   element = expected_element
                   && shape.axis = expected_axis
                   && array.element = expected_element
                   && array.axis = expected_axis
                   && array.bound = shape.bound
                   && payload_ok expected_element array
               | _ -> false
             in
             let rec filter acc values masks =
               match values, masks with
               | [], [] -> Ok (List.rev acc)
               | value :: values, Reference.Boolean keep :: masks ->
                  filter (if keep then value :: acc else acc) values masks
               | _ -> ir_error operation "KARD-E2305"
                        "where mask payload contains a non-Boolean"
             in
             let source_ok, mask_ok, axis_label =
               if valid_shape source Typed.Value Typed.Output source_array
                  && valid_shape mask Typed.Boolean Typed.Output mask_array
               then (true, true, "Output")
               else if
                 valid_shape source Typed.Integer Typed.Asset source_array
                 && valid_shape mask Typed.Boolean Typed.Asset mask_array
               then (true, true, "Asset")
               else (false, false, "")
             in
             if not (source_ok && mask_ok) then
               ir_error operation "KARD-E2305"
                 "where runtime arrays do not match Output or Asset shape and bound"
             else if List.length source_array.payload <> List.length mask_array.payload then
               ir_error operation "KARD-E2305" "where mask cardinality mismatch"
             else
               (match filter [] source_array.payload mask_array.payload with
               | Error _ as error -> error
               | Ok payload ->
                   let _ = axis_label in
                   Ok (Reference.Array { source_array with payload }, extended))
         | Ok (left, _), Ok (right, _) ->
             ir_error operation "KARD-E2305"
               (Printf.sprintf "where got %s and %s"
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

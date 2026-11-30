module I = Array_ir
module T = Typed

type axis_shape = {
  names : string list;
  element : T.element_type;
  axis : T.axis;
  bound : T.bound;
  type_text : string;
}

type operation_row = {
  name : string;
  constructor : string;
  text : string;
  type_text : string;
  span : string;
}

let string_of_z = Z.to_string
let string_of_side = function
  | T.View_outputs -> "outputs"
  | T.View_inputs -> "inputs"
  | T.View_reference_inputs -> "reference_inputs"

let string_of_datum_field_type = function
  | T.Datum_field_int -> "int"

let rec checked_expr_text (checked : T.checked_expr) =
  match checked.T.form with
  | T.Checked_string_literal value -> Printf.sprintf "%S" value
  | T.Checked_integer_literal value -> string_of_z value
  | T.Checked_array_literal values ->
      "[" ^ String.concat ";" (List.map checked_expr_text values) ^ "]"
  | T.Checked_name name -> name
  | T.Checked_projection ->
      (match checked.T.source.Syntax.node with
       | Syntax.Projection path -> String.concat "." path
       | _ -> "projection")
  | T.Checked_int_each value -> "int'(" ^ checked_expr_text value ^ ")"
  | T.Checked_credential_each value ->
      "credential'(" ^ checked_expr_text value ^ ")"
  | T.Checked_lovelace_of value ->
      "lovelace'(" ^ checked_expr_text value ^ ")"
  | T.Checked_sha256_of value ->
      "sha256'(" ^ checked_expr_text value ^ ")"
  | T.Checked_equality_each (left, right) ->
      "(" ^ checked_expr_text left ^ " = " ^ checked_expr_text right ^ ")"
  | T.Checked_equality (left, right) ->
      "(" ^ checked_expr_text left ^ " = " ^ checked_expr_text right ^ ")"
  | T.Checked_mask_where (source, mask) ->
      "(" ^ checked_expr_text source ^ " where " ^ checked_expr_text mask ^ ")"
  | T.Checked_reduction (Syntax.Sum, value) ->
      "+/(" ^ checked_expr_text value ^ ")"
  | T.Checked_membership (left, right) ->
      "(" ^ checked_expr_text left ^ " in " ^ checked_expr_text right ^ ")"
  | T.Checked_greater_equal (left, right) ->
      "(" ^ checked_expr_text left ^ " >= " ^ checked_expr_text right ^ ")"
  | T.Checked_greater_than (left, right) ->
      "(" ^ checked_expr_text left ^ " > " ^ checked_expr_text right ^ ")"
  | T.Checked_arith (op, left, right) ->
      let spelling =
        match op with T.Mul -> " * " | T.Div -> " / " | T.Mod -> " mod "
      in
      "(" ^ checked_expr_text left ^ spelling ^ checked_expr_text right ^ ")"
  | T.Checked_param name ->
      (* The source spelling: the parameter name it is referenced by. *)
      name
  | T.Checked_value_view _ ->
      (* The source spelling, so audit rows stay paste-back-able. *)
      (match checked.T.source.Syntax.node with
       | Syntax.Value_view v ->
           let arg (a : Syntax.view_arg Syntax.located) =
             match a.node with
             | Syntax.View_script_symbol -> "`script"
             | Syntax.View_hex_arg (value, _) -> Printf.sprintf "%S" value
             | Syntax.View_int_arg (value, _) -> Z.to_string value
             | Syntax.View_type_arg (value, _) -> "`" ^ value
           in
           Printf.sprintf "tx[`%s;`%s(%s)]" v.view_domain.node v.view_key.node
             (String.concat ";" (List.map arg v.view_args))
       | _ -> "tx[...])")
  | T.Checked_boolean_and (left, right) ->
      "(" ^ checked_expr_text left ^ " & " ^ checked_expr_text right ^ ")"
  | T.Checked_boolean_or (left, right) ->
      "(" ^ checked_expr_text left ^ " | " ^ checked_expr_text right ^ ")"
  | T.Checked_lookup (source, key, default) ->
      (* Constructor order is (source, key, default) — DEF-J-08: the pattern
         used to bind the first two swapped, rendering lookup(source,key)
         as lookup(key,source) in audit rows. *)
      "lookup(" ^ checked_expr_text source ^ "," ^ checked_expr_text key ^ ","
      ^ (match default with None -> "none" | Some value -> checked_expr_text value)
      ^ ")"
  | T.Checked_reduction ((Syntax.All | Syntax.Any), value) ->
      "unsupported-reduction(" ^ checked_expr_text value ^ ")"

let constructor = function
  | I.Constant _ -> "constant"
  | I.Projection _ -> "projection"
  | I.Reference _ -> "reference"
  | I.Let _ -> "let"
  | I.Membership_each _ -> "membership-each"
  | I.Credential_each _ -> "credential-each"
  | I.Lovelace_of _ -> "lovelace-of"
  | I.Equality_each _ -> "equality-each"
  | I.Equality _ -> "equality"
  | I.Mask_where _ -> "mask-where"
  | I.Bool_to_int_each _ -> "bool-to-int-each"
  | I.Sum _ -> "sum"
  | I.Greater_equal _ -> "greater-equal"
  | I.Greater_than _ -> "greater-than"
  | I.Arith (T.Mul, _, _) -> "mul"
  | I.Arith (T.Div, _, _) -> "div"
  | I.Arith (T.Mod, _, _) -> "mod"
  | I.Value_view _ -> "value-view"
  | I.Param _ -> "param"
  | I.Boolean_and _ -> "boolean-and"
  | I.Boolean_or _ -> "boolean-or"
  | I.Require _ -> "require"

let rec operation_text operation =
  match I.node operation with
  | I.Constant checked -> checked_expr_text checked
  | I.Projection path -> String.concat "." path
  | I.Reference name -> name
  | I.Param name -> name
  | I.Let (name, body) -> "let " ^ name ^ " = " ^ operation_text body
  | I.Membership_each (left, right) ->
      "(" ^ operation_text left ^ " in " ^ operation_text right ^ ")"
  | I.Credential_each value -> "credential'(" ^ operation_text value ^ ")"
  | I.Lovelace_of value -> "lovelace'(" ^ operation_text value ^ ")"
  | I.Equality_each (left, right) ->
      "(" ^ operation_text left ^ " = " ^ operation_text right ^ ")"
  | I.Equality (left, right) ->
      "(" ^ operation_text left ^ " = " ^ operation_text right ^ ")"
  | I.Mask_where (source, mask) ->
      "(" ^ operation_text source ^ " where " ^ operation_text mask ^ ")"
  | I.Bool_to_int_each value -> "int'(" ^ operation_text value ^ ")"
  | I.Sum value -> "+/(" ^ operation_text value ^ ")"
  | I.Greater_equal (left, right) ->
      "(" ^ operation_text left ^ " >= " ^ operation_text right ^ ")"
  | I.Greater_than (left, right) ->
      "(" ^ operation_text left ^ " > " ^ operation_text right ^ ")"
  | I.Arith (op, left, right) ->
      let spelling =
        match op with T.Mul -> " * " | T.Div -> " / " | T.Mod -> " mod "
      in
      "(" ^ operation_text left ^ spelling ^ operation_text right ^ ")"
  | I.Value_view resolved ->
      let identity_text = function
        | T.Fixed bytes -> Bytes.to_string bytes
        | T.Own_script -> "own-script"
      in
      let party_text (party : T.view_party) = identity_text party.T.party in
      (match resolved with
       | T.View_lovelace_at (side, party) ->
           Printf.sprintf "view:lovelace_at:%s:%s"
             (string_of_side side) (party_text party)
       | T.View_asset_at (side, party, cs, tn) ->
           Printf.sprintf "view:asset_at:%s:%s:%s:%s"
             (string_of_side side) (party_text party)
             (identity_text cs) (Bytes.to_string tn)
       | T.View_asset_anywhere (cs, tn) ->
           Printf.sprintf "view:asset:%s:%s" (identity_text cs)
             (Bytes.to_string tn)
       | T.View_reference_asset (cs, tn) ->
           Printf.sprintf "view:reference_asset:%s:%s" (identity_text cs)
             (Bytes.to_string tn)
       | T.View_mint_asset (cs, tn) ->
           Printf.sprintf "view:mint_asset:%s:%s" (identity_text cs)
             (Bytes.to_string tn)
       | T.View_count_at (side, party) ->
           Printf.sprintf "view:count_at:%s:%s"
             (string_of_side side) (party_text party)
       | T.View_mint_count_at policy ->
           Printf.sprintf "view:mint_count_at:%s" (identity_text policy)
       | T.View_mint_count -> "view:mint_count"
       | T.View_datum_tag party ->
           Printf.sprintf "view:datum_tag_at:%s"
             (party_text party)
       | T.View_datum_field (party, field_type, tag, index) ->
           Printf.sprintf "view:datum_field_at:%s:%s:%s:%s"
             (party_text party)
             (string_of_datum_field_type field_type)
             (Z.to_string tag) (Z.to_string index)
       | T.View_validity_from -> "view:validity:from"
       | T.View_validity_to -> "view:validity:to")
  | I.Boolean_and (left, right) ->
      "(" ^ operation_text left ^ " & " ^ operation_text right ^ ")"
  | I.Boolean_or (left, right) ->
      "(" ^ operation_text left ^ " | " ^ operation_text right ^ ")"
  | I.Require (message, predicate) ->
      "require[" ^ Printf.sprintf "%S" message ^ "] " ^ operation_text predicate

let operation_name index operation =
  match I.node operation with
  | I.Let (name, _) -> name
  | _ -> Printf.sprintf "op-%02d" index

let operation_rows plan =
  let rec loop index = function
    | [] -> []
    | operation :: rest ->
        { name = operation_name index operation;
          constructor = constructor (I.node operation);
          text = operation_text operation;
          type_text = T.string_of_type (I.typ operation);
          span = Syntax.string_of_span (I.span operation) }
        :: loop (index + 1) rest
  in
  loop 1 (I.operations plan)

let shape_of_type = function
  | T.Array (element, axis) ->
      Some (element, axis, T.Unbounded, T.string_of_type (T.Array (element, axis)))
  | T.Shaped_array (element, shape) ->
      Some (element, shape.T.axis, shape.T.bound,
            T.string_of_type (T.Shaped_array (element, shape)))
  | T.Keyed_array (key, element, shape) ->
      Some (element, shape.T.axis, shape.T.bound,
            T.string_of_type (T.Keyed_array (key, element, shape)))
  | T.Option_array (element, shape) ->
      Some (element, shape.T.axis, shape.T.bound,
            T.string_of_type (T.Option_array (element, shape)))
  | T.Scalar _ | T.Option _ -> None

let add_name name names =
  if List.exists (String.equal name) names then names else names @ [ name ]

let shape_key element axis bound =
  T.string_of_element_type element ^ "|" ^ T.string_of_axis axis ^ "|"
  ^ T.string_of_bound bound

let equal_bound left right =
  match left, right with
  | T.Unbounded, T.Unbounded -> true
  | T.Static left, T.Static right -> Z.equal left right
  | T.Dynamic left, T.Dynamic right ->
      String.equal left.guard_id right.guard_id
      && String.equal left.source right.source
      && Z.equal left.maximum right.maximum
  | _ -> false

let operation_children operation =
  match I.node operation with
  | I.Let (_, body) | I.Credential_each body | I.Lovelace_of body
  | I.Bool_to_int_each body | I.Sum body -> [ body ]
  | I.Membership_each (left, right) | I.Equality_each (left, right)
  | I.Equality (left, right) | I.Mask_where (left, right)
  | I.Greater_equal (left, right) | I.Greater_than (left, right)
  | I.Arith (_, left, right)
  | I.Boolean_and (left, right)
  | I.Boolean_or (left, right) -> [ left; right ]
  | I.Value_view _ -> []
  | I.Param _ -> []
  | I.Require (_, predicate) -> [ predicate ]
  | I.Constant _ | I.Projection _ | I.Reference _ -> []

let collect_shapes plan =
  let rec walk_list index shapes bounds = function
    | [] -> (index, shapes, bounds)
    | operation :: rest ->
        let index, shapes, bounds = walk_operation index shapes bounds operation in
        walk_list index shapes bounds rest
  and walk_operation index shapes bounds operation =
    let name = operation_name index operation in
    let shapes, bounds =
      match shape_of_type (I.typ operation) with
      | None -> (shapes, bounds)
      | Some (element, axis, bound, type_text) ->
          let key = shape_key element axis bound in
          let shapes =
            match List.find_opt
                    (fun row -> shape_key row.element row.axis row.bound = key)
                    shapes with
            | Some _ ->
                List.map
                  (fun row ->
                    if shape_key row.element row.axis row.bound = key
                    then { row with names = add_name name row.names }
                    else row) shapes
            | None ->
                shapes @ [ { names = [ name ]; element; axis; bound; type_text } ]
          in
          let bounds =
            if List.exists (equal_bound bound) bounds then bounds else bounds @ [ bound ]
          in
          (shapes, bounds)
    in
    walk_list (index + 1) shapes bounds (operation_children operation)
  in
  let _, shapes, bounds = walk_list 1 [] [] (I.operations plan) in
  (shapes, bounds)

(* Symbolic constructor counts use occurrence semantics: every visit in the
   complete operation graph is counted, including repeated shared subtrees.
   Array_ir.operation has no stable exported node identity, so occurrence is
   the deterministic and observable policy.  The roots are visited in the
   stable [operations] order; children use the node-constructor order above. *)
let count_constructors plan =
  let rec add name = function
    | [] -> [ (name, 1) ]
    | (existing, count) :: rest when String.equal existing name ->
        (existing, count + 1) :: rest
    | item :: rest -> item :: add name rest
  in
  let rec walk acc operation =
    let acc = add (constructor (I.node operation)) acc in
    List.fold_left walk acc (operation_children operation)
  in
  List.fold_left walk [] (I.operations plan)

let axis_shapes_and_bounds = collect_shapes
let symbolic_operation_counts = count_constructors


module I = Array_ir
module T = Typed
module E = Flagship_envelope
module Arts = Cabol_backend.Backend_artifacts
module F01 = Fc01_residual

type error = { code : string; message : string }
let string_of_error error = error.code ^ ": " ^ error.message

type source_granularity = Named_language | Coarse_program
type fusion_status = Not_applied
type duplicate_policy = Duplicate_rejected | Multiplicity_preserved | Not_applicable
type key_policy = Keyed_lookup_not_applicable
type missing_policy = Missing_default_not_applicable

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

type materialization = { phase : string; description : string }
type source_map_report = { status : E.source_map; granularity : source_granularity }
type symbolic_cost = { label : string; operation_counts : (string * int) list }

type artifact_evidence = {
  uplc_text_bytes : int;
  uplc_compact_text_bytes : E.artifact_size;
  flat_serialized : E.artifact_size;
  double_cbor : E.artifact_size;
  fingerprint : string;
}

type cost_evidence = {
  exunits : E.exunits;
  tool : string;
  detected_version : string;
  supported_target : string;
  protocol_target : string;
  cost_model : string;
  execution_input : string;
}

type t = {
  flagship : E.flagship;
  scenario : string;
  honesty_mode : string;
  observed_decision : E.decision;
  expected_decision : E.decision;
  expected_decision_agrees : bool;
  axis_shapes : axis_shape list;
  bounds : T.bound list;
  pre_fusion : operation_row list;
  post_fusion : operation_row list;
  fusion : fusion_status;
  materializations : materialization list;
  key_policy : key_policy;
  duplicate_policy : duplicate_policy;
  missing_policy : missing_policy;
  source_map : source_map_report;
  ceiling_checks : E.ceiling_check list;
  symbolic_cost : symbolic_cost;
  artifact : artifact_evidence;
  cost : cost_evidence;
}

let fail code message = Error { code; message }
let plan_error message = fail "K5-E-PLAN" message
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

let equal_element left right =
  match left, right with
  | T.Integer, T.Integer | T.Boolean, T.Boolean | T.String, T.String
  | T.Address, T.Address | T.Value, T.Value | T.Lovelace, T.Lovelace
  | T.Posix_time, T.Posix_time
  | T.Payment_key_hash, T.Payment_key_hash -> true
  | _ -> false

let equal_axis left right =
  match left, right with
  | T.Output, T.Output | T.Signer, T.Signer | T.Asset, T.Asset -> true
  | T.Declared_row left, T.Declared_row right -> String.equal left right
  | _ -> false

let equal_bound left right =
  match left, right with
  | T.Unbounded, T.Unbounded -> true
  | T.Static left, T.Static right -> Z.equal left right
  | T.Dynamic left, T.Dynamic right ->
      String.equal left.guard_id right.guard_id
      && String.equal left.source right.source
      && Z.equal left.maximum right.maximum
  | _ -> false

let equal_type left right =
  match left, right with
  | T.Scalar left, T.Scalar right -> equal_element left right
  | T.Array (left_element, left_axis), T.Array (right_element, right_axis) ->
      equal_element left_element right_element && equal_axis left_axis right_axis
  | T.Shaped_array (left_element, left_shape), T.Shaped_array (right_element, right_shape)
  | T.Option_array (left_element, left_shape), T.Option_array (right_element, right_shape) ->
      equal_element left_element right_element
      && equal_axis left_shape.axis right_shape.axis
      && equal_bound left_shape.bound right_shape.bound
  | T.Keyed_array (left_key, left_element, left_shape),
    T.Keyed_array (right_key, right_element, right_shape) ->
      equal_element left_key right_key && equal_element left_element right_element
      && equal_axis left_shape.axis right_shape.axis
      && equal_bound left_shape.bound right_shape.bound
  | T.Option left, T.Option right -> equal_element left right
  | _ -> false

let equal_position left right = left.Syntax.line = right.Syntax.line
  && left.Syntax.column = right.Syntax.column

let equal_span left right =
  equal_position left.Syntax.start_pos right.Syntax.start_pos
  && equal_position left.Syntax.end_pos right.Syntax.end_pos

let rec equal_expr left right =
  match left, right with
  | Syntax.String_literal left, Syntax.String_literal right -> String.equal left right
  | Syntax.Integer_literal left, Syntax.Integer_literal right -> Z.equal left right
  | Syntax.Array_literal left, Syntax.Array_literal right ->
      equal_located_list equal_expr left right
  | Syntax.Name left, Syntax.Name right -> String.equal left right
  | Syntax.Projection left, Syntax.Projection right ->
      equal_string_list left right
  | Syntax.Int_each left, Syntax.Int_each right
  | Syntax.Credential_each left, Syntax.Credential_each right
  | Syntax.Lovelace_of left, Syntax.Lovelace_of right
  | Syntax.Reduction (Syntax.Sum, left), Syntax.Reduction (Syntax.Sum, right) ->
      equal_located equal_expr left right
  | Syntax.Equality_each (left_a, left_b), Syntax.Equality_each (right_a, right_b)
  | Syntax.Mask_where (left_a, left_b), Syntax.Mask_where (right_a, right_b)
  | Syntax.Membership (left_a, left_b), Syntax.Membership (right_a, right_b)
  | Syntax.Greater_equal (left_a, left_b), Syntax.Greater_equal (right_a, right_b)
  | Syntax.Boolean_and (left_a, left_b), Syntax.Boolean_and (right_a, right_b)
  | Syntax.Boolean_or (left_a, left_b), Syntax.Boolean_or (right_a, right_b) ->
      equal_located equal_expr left_a right_a
      && equal_located equal_expr left_b right_b
  | Syntax.Lookup (left_source, left_key, left_default),
    Syntax.Lookup (right_source, right_key, right_default) ->
      equal_located equal_expr left_source right_source
      && equal_located equal_expr left_key right_key
      && equal_optional_located equal_expr left_default right_default
  | _ -> false

and equal_located equal left right =
  equal_span left.Syntax.span right.Syntax.span && equal left.Syntax.node right.Syntax.node

and equal_located_list equal left right =
  match left, right with
  | [], [] -> true
  | left :: left_rest, right :: right_rest ->
      equal_located equal left right && equal_located_list equal left_rest right_rest
  | _ -> false

and equal_optional_located equal left right =
  match left, right with
  | None, None -> true
  | Some left, Some right -> equal_located equal left right
  | _ -> false

and equal_string_list left right =
  match left, right with
  | [], [] -> true
  | left :: left_rest, right :: right_rest ->
      String.equal left right && equal_string_list left_rest right_rest
  | _ -> false

let equal_checked_expr left right =
  equal_type left.T.typ right.T.typ
  && equal_located equal_expr left.T.source right.T.source
  && String.equal (checked_expr_text left) (checked_expr_text right)

let equal_checked_program left right =
  let rec loop left right =
    match left, right with
    | [], [] -> true
    | T.Checked_binding left :: left_rest, T.Checked_binding right :: right_rest ->
        String.equal left.T.source_binding.node.name.node
          right.T.source_binding.node.name.node
        && equal_span left.T.source_binding.span right.T.source_binding.span
        && equal_checked_expr left.T.value right.T.value
        && loop left_rest right_rest
    | T.Checked_require left :: left_rest, T.Checked_require right :: right_rest ->
        String.equal left.T.source_require.node.message.node
          right.T.source_require.node.message.node
        && equal_span left.T.source_require.span right.T.source_require.span
        && equal_checked_expr left.T.predicate right.T.predicate
        && loop left_rest right_rest
    | _ -> false
  in
  loop left right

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

let rec same_operation left right =
  equal_type (I.typ left) (I.typ right) && equal_span (I.span left) (I.span right)
  && match I.node left, I.node right with
     | I.Constant a, I.Constant b -> equal_checked_expr a b
     | I.Projection a, I.Projection b -> equal_string_list a b
     | I.Reference a, I.Reference b -> String.equal a b
     | I.Let (an, ab), I.Let (bn, bb) -> String.equal an bn && same_operation ab bb
     | I.Membership_each (a1, a2), I.Membership_each (b1, b2)
     | I.Equality_each (a1, a2), I.Equality_each (b1, b2)
     | I.Equality (a1, a2), I.Equality (b1, b2)
     | I.Mask_where (a1, a2), I.Mask_where (b1, b2)
     | I.Greater_equal (a1, a2), I.Greater_equal (b1, b2)
     | I.Boolean_and (a1, a2), I.Boolean_and (b1, b2)
     | I.Boolean_or (a1, a2), I.Boolean_or (b1, b2) ->
         same_operation a1 b1 && same_operation a2 b2
     | I.Credential_each a, I.Credential_each b
     | I.Lovelace_of a, I.Lovelace_of b
     | I.Bool_to_int_each a, I.Bool_to_int_each b
     | I.Sum a, I.Sum b -> same_operation a b
     | I.Require (am, ap), I.Require (bm, bp) ->
         String.equal am bm && same_operation ap bp
     | _ -> false

let same_list compare left right =
  let rec loop left right =
    match left, right with
    | [], [] -> true
    | a :: left, b :: right -> compare a b && loop left right
    | _ -> false
  in
  loop left right

let same_plan left right =
  equal_checked_program (I.checked_program left) (I.checked_program right)
  && same_operation (I.root left) (I.root right)
  && same_list same_operation (I.operations left) (I.operations right)

let artifact_of_evidence ~expected evidence artifact =
  match E.validate_evidence evidence artifact with
  | Error message -> fail "K5-E-EVIDENCE" message
  | Ok report ->
      if not (match report.E.flagship, expected with
              | E.FC01, E.FC01 | E.FC03, E.FC03 | E.FC05, E.FC05 -> true
              | _ -> false) then
        fail "K5-E-FLAGSHIP-MISMATCH"
          "evidence flagship does not match canonical constructor"
      else if not (String.equal report.honesty_mode "fixture-residual") then
        fail "K5-E-RESIDUAL-MODE" "evidence report is not fixture-residual"
      else
        match report.source_map with
        | E.Present metrics when metrics.byte_size > 0 && metrics.source_count > 0
                                  && metrics.name_count > 0
                                  && metrics.mapping_segment_count > 0 -> Ok report
        | E.Present _ | E.Unavailable _ ->
            fail "K5-E-SOURCE-MAP" "canonical artifact has no usable source map"

let map_names artifact =
  match artifact.Arts.source_map_v3 with
  | None -> Error "source map was not emitted"
  | Some text ->
      (try
         match Yojson.Safe.from_string text with
         | `Assoc fields ->
             (match List.find_opt
                      (fun (name, _) -> String.equal name "names") fields with
              | Some (_, `List values) ->
                  let rec strings acc = function
                    | [] -> Ok (List.rev acc)
                    | `String value :: rest -> strings (value :: acc) rest
                    | _ -> Error "source map names are not strings"
                  in
                  strings [] values
              | _ -> Error "source map names are unavailable")
         | _ -> Error "source map root is not an object"
       with Yojson.Json_error message -> Error ("source map JSON: " ^ message))

let has_exact_name name names = List.exists (String.equal name) names

let has_generated_name base names =
  let is_digit character = character >= '0' && character <= '9' in
  List.exists
    (fun value ->
      String.equal base value
      || (String.length value > String.length base
          && String.sub value 0 (String.length base) = base
          && String.for_all is_digit
               (String.sub value (String.length base)
                  (String.length value - String.length base))))
    names

let canonical_language_binding_names =
  [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
    "beneficiary_signed"; "custodian_signed"; "paid_enough"; "unlocked";
    "claim_ok"; "claim_action"; "cancel_action"; "claim_selected";
    "cancel_selected"; "authorized"; "signed"; "votes"; "count"; "enough";
    "fc05_beneficiary_signed"; "fc05_custodian_signed"; "fc05_paid_enough";
    "fc05_unlocked"; "fc05_claim_action"; "fc05_cancel_action" ]

(* These are the complete binding names that survive the canonical backend
   residual/source-map path.  Some generated names carry the residual's
   stable frontend prefix; they are still exact source-map names, not a
   substring classification. *)
let fc01_map_binding_names = [ "paid_enough"; "unlocked"; "claim_ok" ]
let fc05_map_binding_names =
  [ "fc05_beneficiary_signed"; "fc05_custodian_signed";
    "fc05_paid_enough"; "fc05_unlocked"; "fc05_claim_action";
    "fc05_cancel_action" ]

let dynamic_bound_in_type = function
  | T.Array _ | T.Scalar _ | T.Option _ -> None
  | T.Shaped_array (_, shape) | T.Keyed_array (_, _, shape)
  | T.Option_array (_, shape) ->
      (match shape.T.bound with
       | T.Dynamic { guard_id; source; maximum } ->
           Some (guard_id, source, maximum)
       | T.Unbounded | T.Static _ -> None)

let rec dynamic_bound_in_operation operation =
  match dynamic_bound_in_type (I.typ operation) with
  | Some guard -> Some guard
  | None ->
      let children = operation_children operation in
      let rec first = function
        | [] -> None
        | child :: rest ->
            (match dynamic_bound_in_operation child with
             | Some guard -> Some guard
             | None -> first rest)
      in
      first children

let dynamic_bound plan =
  let rec loop = function
    | [] -> None
    | operation :: rest ->
        (match dynamic_bound_in_operation operation with
         | Some guard -> Some guard
         | None -> loop rest)
  in
  loop (I.operations plan)

let check_granularity expected ~required_names artifact =
  match map_names artifact with
  | Error message -> fail "K5-E-SOURCE-MAP" message
  | Ok names ->
      (match expected with
       | Named_language when List.for_all (fun name -> has_generated_name name names)
                              required_names -> Ok Named_language
       | Coarse_program when has_exact_name "PROGRAM" names
                         && not (List.exists
                                   (fun name -> has_generated_name name names)
                                   canonical_language_binding_names) -> Ok Coarse_program
       | Named_language -> fail "K5-E-SOURCE-MAP"
           "canonical named-language map has no language binding names"
       | Coarse_program -> fail "K5-E-SOURCE-MAP"
           "canonical coarse-program map has unexpected language binding names")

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

let make_report ~expected ~plan ~artifact ~evidence ~granularity
    ~required_names ~duplicate_policy ~materializations =
  match artifact_of_evidence ~expected evidence artifact with
  | Error _ as error -> error
  | Ok evidence_report ->
      (match check_granularity granularity ~required_names artifact with
       | Error _ as error -> error
       | Ok granularity ->
           let axis_shapes, bounds = collect_shapes plan in
           let rows = operation_rows plan in
           Ok { flagship = expected; scenario = evidence_report.E.scenario;
                honesty_mode = evidence_report.E.honesty_mode;
                observed_decision = evidence_report.E.observed_decision;
                expected_decision = evidence_report.E.expected_decision;
                expected_decision_agrees = evidence_report.E.expected_decision_agrees;
                axis_shapes; bounds; pre_fusion = rows; post_fusion = rows;
                fusion = Not_applied; materializations;
                key_policy = Keyed_lookup_not_applicable;
                duplicate_policy; missing_policy = Missing_default_not_applicable;
                source_map = { status = evidence_report.E.source_map; granularity };
                ceiling_checks = E.ceiling_checks evidence_report;
                symbolic_cost = { label = "non-exunit/non-budget";
                                  operation_counts = count_constructors plan };
                artifact = { uplc_text_bytes = evidence_report.E.uplc_text_bytes;
                             uplc_compact_text_bytes = evidence_report.E.uplc_compact_text_bytes;
                             flat_serialized = evidence_report.E.flat_serialized;
                             double_cbor = evidence_report.E.double_cbor;
                             fingerprint = evidence_report.E.build_fingerprint };
                cost = { exunits = evidence_report.E.exunits; tool = evidence_report.E.tool;
                         detected_version = evidence_report.E.detected_version;
                         supported_target = evidence_report.E.supported_target;
                         protocol_target = evidence_report.E.protocol_target;
                         cost_model = evidence_report.E.cost_model;
                         execution_input = evidence_report.E.execution_input } })

let checked_equal left right = equal_checked_program left right

let fc01 ~checked ~plan ~artifact ~evidence =
  let artifact_checked = F01.checked artifact in
  match Fc01.validate_plan plan,
        Fc01.validate_plan (F01.array_plan artifact_checked) with
  | Error error, _ | _, Error error -> plan_error (F01.string_of_error error)
  | Ok (), Ok () ->
      if not (checked_equal (F01.checked_program checked)
                (F01.checked_program artifact_checked)) then
        plan_error "FC01 supplied checked plan is not the artifact plan"
      else if not (same_plan plan (F01.array_plan artifact_checked)) then
        plan_error "FC01 supplied Array_ir plan is not the artifact plan"
      else
        (match (F01.outcome artifact).Cabol_backend.Compile.artifacts with
         | None -> fail "K5-E-RESIDUAL-MODE" "FC01 artifact has no compiled backend artifact"
         | Some backend_artifact ->
             make_report ~expected:E.FC01 ~plan ~artifact:backend_artifact ~evidence
               ~granularity:Named_language
               ~required_names:fc01_map_binding_names
               ~duplicate_policy:Not_applicable
               ~materializations:
                 [ { phase = "fixture-prepared";
                     description = "outputs become (beneficiary-match-tag, lovelace) rows" };
                   { phase = "residual";
                     description = "selection, sum, amount threshold, inclusive validity threshold, conjunction, decision" } ])

let fc03 ~extracted ~artifact ~evidence =
  let compiled = Fc03_residual.compiled_plan artifact in
  let extract_with_actual_guard value =
    match dynamic_bound (Fc03_residual.plan value) with
    | None -> Fc03_residual.extract (Fc03_residual.plan value)
    | Some (guard_id, source, maximum) ->
        Fc03_residual.extract ~guard_id ~guard_source:source ~maximum
          (Fc03_residual.plan value)
  in
  match extract_with_actual_guard extracted, extract_with_actual_guard compiled with
  | Error error, _ | _, Error error -> plan_error (Typed.string_of_error error)
  | Ok _, Ok _ ->
      let plan = Fc03_residual.plan extracted in
      if not (same_plan plan (Fc03_residual.plan compiled)) then
        plan_error "FC03 supplied plan is not the compiled artifact plan"
      else
        make_report ~expected:E.FC03 ~plan
          ~artifact:(Fc03_residual.backend_artifact artifact) ~evidence
          ~granularity:Coarse_program ~required_names:[]
          ~duplicate_policy:Duplicate_rejected
          ~materializations:
            [ { phase = "fixture-prepared";
                description = "runtime signers become bounded authorized membership 0/1 rows" };
              { phase = "residual";
                description = "list walk, sum, threshold comparison, accept/error decision" } ]

let fc05 ~checked ~plan ~artifact ~evidence =
  let artifact_checked = Fc05_residual.checked artifact in
  match Fc05.validate_plan plan, Fc05.validate_plan (Fc05_residual.array_plan artifact) with
  | Error error, _ | _, Error error -> plan_error (Fc05_residual.string_of_error error)
  | Ok (), Ok () ->
      if not (checked_equal (Fc05.checked checked) (Fc05.checked artifact_checked)) then
        plan_error "FC05 supplied checked plan is not the artifact plan"
      else if not (same_plan plan (Fc05_residual.array_plan artifact)) then
        plan_error "FC05 supplied Array_ir plan is not the artifact plan"
      else
        (match (Fc05_residual.outcome artifact).Cabol_backend.Compile.artifacts with
         | None -> fail "K5-E-RESIDUAL-MODE" "FC05 artifact has no compiled backend artifact"
         | Some backend_artifact ->
            make_report ~expected:E.FC05 ~plan ~artifact:backend_artifact ~evidence
               ~granularity:Named_language
               ~required_names:fc05_map_binding_names
               ~duplicate_policy:Multiplicity_preserved
               ~materializations:
                 [ { phase = "fixture-prepared";
                     description = "outputs become match-tag/lovelace rows; signers become membership rows; action becomes a tag" };
                   { phase = "residual";
                     description = "claim/cancel dispatch and final decision" } ])

let json_string value = `String value
let json_z value = `String (string_of_z value)

let json_bound = function
  | T.Unbounded -> `Assoc [ "kind", `String "unbounded" ]
  | T.Static value ->
      `Assoc [ "kind", `String "static"; "value", json_z value ]
  | T.Dynamic guard ->
      `Assoc [ "kind", `String "dynamic";
               "guard_id", json_string guard.guard_id;
               "source", json_string guard.source;
               "maximum", json_z guard.maximum ]

let string_of_axis = function
  | T.Output -> "Output"
  | T.Signer -> "Signer"
  | T.Asset -> "Asset"
  | T.Input -> "Input"
  | T.Declared_row name -> "Declared_row(" ^ name ^ ")"

let string_of_granularity = function
  | Named_language -> "named-language"
  | Coarse_program -> "coarse-program"

let string_of_duplicate_policy = function
  | Duplicate_rejected -> "rejected"
  | Multiplicity_preserved -> "preserved"
  | Not_applicable -> "not-applicable"

let json_size = function
  | E.Available value ->
      `Assoc [ "status", `String "available"; "bytes", `Int value ]
  | E.Unavailable reason ->
      `Assoc [ "status", `String "unavailable"; "reason", `String reason ]

let json_source_map = function
  | E.Unavailable reason ->
      `Assoc [ "status", `String "unavailable"; "reason", `String reason ]
  | E.Present metrics ->
      `Assoc [ "status", `String "present";
               "byte_size", `Int metrics.E.byte_size;
               "source_count", `Int metrics.E.source_count;
               "name_count", `Int metrics.E.name_count;
               "mapping_segment_count", `Int metrics.E.mapping_segment_count ]

let json_exunits = function
  | E.Measured { cpu; memory } ->
      `Assoc [ "status", `String "measured"; "cpu", `Int cpu; "memory", `Int memory ]
  | E.Uncosted reason ->
      `Assoc [ "status", `String "uncosted"; "reason", `String reason ]

let json_ceiling_check check =
  let status =
    match check.E.status with
    | E.Within { actual; ceiling } ->
        `Assoc [ "status", `String "within"; "actual", `Int actual;
                 "ceiling", `Int ceiling ]
    | E.Exceeded { actual; ceiling } ->
        `Assoc [ "status", `String "exceeded"; "actual", `Int actual;
                 "ceiling", `Int ceiling ]
    | E.Optional_unavailable reason ->
        `Assoc [ "status", `String "unavailable"; "reason", `String reason ]
  in
  `Assoc [ "metric", `String (E.string_of_ceiling_metric check.metric);
           "status", status ]

let to_compact_json report =
  let operation row =
    `Assoc [ "name", json_string row.name;
             "constructor", json_string row.constructor;
             "text", json_string row.text;
             "type", json_string row.type_text;
             "span", json_string row.span ]
  in
  let axis_shape row =
    `Assoc [ "names", `List (List.map json_string row.names);
             "element", json_string (T.string_of_element_type row.element);
             "axis", json_string (string_of_axis row.axis);
             "bound", json_bound row.bound;
             "type", json_string row.type_text ]
  in
  let materialization value =
    `Assoc [ "phase", json_string value.phase;
             "description", json_string value.description ]
  in
  let counts = List.map (fun (name, count) ->
    `Assoc [ "constructor", json_string name; "count", `Int count ])
    report.symbolic_cost.operation_counts
  in
  let cost = report.cost in
  Yojson.Safe.to_string (`Assoc
    [ "flagship", json_string (E.string_of_flagship report.flagship);
      "scenario", json_string report.scenario;
      "honesty_mode", json_string report.honesty_mode;
      "observed_decision", json_string (E.string_of_decision report.observed_decision);
      "expected_decision", json_string (E.string_of_decision report.expected_decision);
      "expected_decision_agrees", `Bool report.expected_decision_agrees;
      "axis_shapes", `List (List.map axis_shape report.axis_shapes);
      "bounds", `List (List.map json_bound report.bounds);
      "pre_fusion", `List (List.map operation report.pre_fusion);
      "post_fusion", `List (List.map operation report.post_fusion);
      "fusion", json_string "not-applied";
      "materializations", `List (List.map materialization report.materializations);
      "key_policy", json_string "not-applicable";
      "duplicate_policy", json_string (string_of_duplicate_policy report.duplicate_policy);
      "missing_policy", json_string "not-applicable";
      "source_map", `Assoc [ "status", json_source_map report.source_map.status;
                              "granularity", json_string (string_of_granularity report.source_map.granularity) ];
      "ceiling_checks", `List
        (List.map json_ceiling_check report.ceiling_checks);
      "symbolic_cost", `Assoc [ "label", json_string report.symbolic_cost.label;
                                  "operation_counts", `List counts ];
      "artifact", `Assoc [ "uplc_text_bytes", `Int report.artifact.uplc_text_bytes;
                            "uplc_compact_text_bytes", json_size report.artifact.uplc_compact_text_bytes;
                            "flat_serialized", json_size report.artifact.flat_serialized;
                            "double_cbor", json_size report.artifact.double_cbor;
                            "build_fingerprint", json_string report.artifact.fingerprint ];
      "cost", `Assoc [ "exunits", json_exunits cost.exunits;
                         "tool", json_string cost.tool;
                         "detected_version", json_string cost.detected_version;
                         "supported_target", json_string cost.supported_target;
                         "protocol_target", json_string cost.protocol_target;
                         "cost_model", json_string cost.cost_model;
                         "execution_input", json_string cost.execution_input ] ])

let to_text report =
  let scalar value = Yojson.Safe.to_string (`String value) in
  let operation row =
    Printf.sprintf "operation name=%s constructor=%s text=%s type=%s span=%s"
      (scalar row.name) (scalar row.constructor) (scalar row.text)
      (scalar row.type_text) (scalar row.span)
  in
  let axis_shape row =
    Printf.sprintf "axis_shape names=%s element=%s axis=%s bound=%s type=%s"
      (scalar (String.concat "," row.names))
      (scalar (T.string_of_element_type row.element))
      (scalar (string_of_axis row.axis))
      (scalar (Yojson.Safe.to_string (json_bound row.bound)))
      (scalar row.type_text)
  in
  let bound value = "bound=" ^ scalar (Yojson.Safe.to_string (json_bound value)) in
  let materialization value =
    "materialization phase=" ^ scalar value.phase ^ " description="
    ^ scalar value.description
  in
  let count (name, number) =
    Printf.sprintf "symbolic_count name=%s count=%s" (scalar name)
      (scalar (string_of_int number))
  in
  let ceiling check =
    let metric = scalar (E.string_of_ceiling_metric check.E.metric) in
    match check.E.status with
    | E.Within { actual; ceiling } ->
        Printf.sprintf "ceiling metric=%s status=%s actual=%s ceiling=%s"
          metric (scalar "within") (scalar (string_of_int actual))
          (scalar (string_of_int ceiling))
    | E.Exceeded { actual; ceiling } ->
        Printf.sprintf "ceiling metric=%s status=%s actual=%s ceiling=%s"
          metric (scalar "exceeded") (scalar (string_of_int actual))
          (scalar (string_of_int ceiling))
    | E.Optional_unavailable reason ->
        Printf.sprintf "ceiling metric=%s status=%s unavailable_reason=%s"
          metric (scalar "unavailable") (scalar reason)
  in
  let cost = report.cost in
  String.concat "\n"
    ([ "flagship=" ^ scalar (E.string_of_flagship report.flagship);
       "scenario=" ^ scalar report.scenario;
       "honesty_mode=" ^ scalar report.honesty_mode;
       "observed_decision=" ^ scalar (E.string_of_decision report.observed_decision);
       "expected_decision=" ^ scalar (E.string_of_decision report.expected_decision);
       "expected_decision_agrees=" ^ scalar (string_of_bool report.expected_decision_agrees);
       "fusion=" ^ scalar "not-applied";
       "key_policy=" ^ scalar "not-applicable";
       "duplicate_policy=" ^ scalar (string_of_duplicate_policy report.duplicate_policy);
       "missing_policy=" ^ scalar "not-applicable";
       "source_map_granularity=" ^ scalar (string_of_granularity report.source_map.granularity);
       "source_map=" ^ scalar (Yojson.Safe.to_string (json_source_map report.source_map.status));
       "symbolic_cost_label=" ^ scalar report.symbolic_cost.label;
       "artifact_fingerprint=" ^ scalar report.artifact.fingerprint;
       "uplc_text_bytes=" ^ scalar (string_of_int report.artifact.uplc_text_bytes);
       "uplc_compact_text_bytes=" ^ scalar (Yojson.Safe.to_string (json_size report.artifact.uplc_compact_text_bytes));
       "flat_serialized=" ^ scalar (Yojson.Safe.to_string (json_size report.artifact.flat_serialized));
       "double_cbor=" ^ scalar (Yojson.Safe.to_string (json_size report.artifact.double_cbor));
       "cost_exunits=" ^ scalar (Yojson.Safe.to_string (json_exunits cost.exunits));
       "cost_tool=" ^ scalar cost.tool;
       "cost_detected_version=" ^ scalar cost.detected_version;
       "cost_supported_target=" ^ scalar cost.supported_target;
       "cost_protocol_target=" ^ scalar cost.protocol_target;
       "cost_model=" ^ scalar cost.cost_model;
       "cost_execution_input=" ^ scalar cost.execution_input ]
     @ List.map axis_shape report.axis_shapes
     @ List.map bound report.bounds
     @ [ "pre_fusion=" ^ string_of_int (List.length report.pre_fusion) ]
     @ List.map operation report.pre_fusion
     @ [ "post_fusion=" ^ string_of_int (List.length report.post_fusion) ]
     @ List.map operation report.post_fusion
     @ List.map materialization report.materializations
     @ List.map ceiling report.ceiling_checks
     @ List.map count report.symbolic_cost.operation_counts)
    ^ "\n"

module J = Yojson.Safe

type array_row = {
  span : Syntax.span;
  element : Typed.element_type;
  axis : Typed.axis;
  bound : Typed.bound;
}

type bound_row = {
  span : Syntax.span;
  axis : Typed.axis;
  bound : Typed.bound;
}

type guard_row = {
  guard_id : string;
  source : string;
  maximum : Z.t;
  axis : Typed.axis;
  span : Syntax.span;
}

type duplicate_policy = Reject_duplicates

type missing_policy =
  | Return_option
  | Explicit_default of {
      element : Typed.element_type;
      span : Syntax.span;
    }

type lookup_row = {
  span : Syntax.span;
  source_path : string list option;
  key_element : Typed.element_type;
  value_element : Typed.element_type;
  axis : Typed.axis;
  bound : Typed.bound;
  duplicate_policy : duplicate_policy;
  missing_policy : missing_policy;
  result_type : Typed.typ;
}

type location =
  | Span of Syntax.span
  | Path of string

type diagnostic = {
  stage : string;
  code : string;
  location : location;
  message : string;
}

type t = {
  arrays : array_row list;
  bounds : bound_row list;
  guards : guard_row list;
  lookups : lookup_row list;
}

let arrays object_ = object_.arrays
let bounds object_ = object_.bounds
let guards object_ = object_.guards
let lookups object_ = object_.lookups

let of_typed_error (error : Typed.error) =
  { stage = "typed"; code = error.code; location = Span error.span;
    message = error.message }

let of_schema_error (error : Typed.schema_error) =
  { stage = "typed-schema"; code = error.code; location = Path error.path;
    message = error.message }

let of_reference_error (error : Reference.error) =
  { stage = "reference"; code = error.code; location = Span error.span;
    message = error.message }

let rec array_info typ =
  match typ with
  | Typed.Array (element, axis) -> Some (element, axis, Typed.Unbounded)
  | Typed.Shaped_array (element, shape)
  | Typed.Option_array (element, shape) ->
      Some (element, shape.Typed.axis, shape.Typed.bound)
  | Typed.Keyed_array (_, value, shape) ->
      Some (value, shape.Typed.axis, shape.Typed.bound)
  | Typed.Scalar _ | Typed.Option _ -> None

and axis_json axis =
  match axis with
  | Typed.Output -> `Assoc [ ("kind", `String "output") ]
  | Typed.Signer -> `Assoc [ ("kind", `String "signer") ]
  | Typed.Asset -> `Assoc [ ("kind", `String "asset") ]
  | Typed.Input -> `Assoc [ ("kind", `String "input") ]
  | Typed.Declared_row name ->
      `Assoc [ ("kind", `String "declared_row"); ("name", `String name) ]

and bound_json bound =
  match bound with
  | Typed.Unbounded -> `Assoc [ ("kind", `String "unbounded") ]
  | Typed.Static maximum ->
      `Assoc [ ("kind", `String "static");
               ("maximum", `String (Z.to_string maximum)) ]
  | Typed.Dynamic { guard_id; source; maximum } ->
      `Assoc [ ("kind", `String "dynamic"); ("guard_id", `String guard_id);
               ("source", `String source);
               ("maximum", `String (Z.to_string maximum)) ]

and position_json position =
  `Assoc [ ("line", `Int position.Syntax.line);
           ("column", `Int position.Syntax.column) ]

and span_json span =
  `Assoc [ ("start", position_json span.Syntax.start_pos);
           ("end", position_json span.Syntax.end_pos) ]

let type_json typ =
  let element_json element = `String (Typed.string_of_element_type element) in
  let shape_json shape =
    `Assoc [ ("axis", axis_json shape.Typed.axis);
             ("bound", bound_json shape.Typed.bound) ]
  in
  match typ with
  | Typed.Scalar element ->
      `Assoc [ ("kind", `String "scalar"); ("element", element_json element) ]
  | Typed.Array (element, axis) ->
      `Assoc [ ("kind", `String "array"); ("element", element_json element);
               ("axis", axis_json axis);
               ("bound", bound_json Typed.Unbounded) ]
  | Typed.Shaped_array (element, shape) ->
      `Assoc [ ("kind", `String "shaped_array");
               ("element", element_json element); ("shape", shape_json shape) ]
  | Typed.Keyed_array (key, value, shape) ->
      `Assoc [ ("kind", `String "keyed_array");
               ("key_element", element_json key);
               ("value_element", element_json value);
               ("shape", shape_json shape) ]
  | Typed.Option element ->
      `Assoc [ ("kind", `String "option"); ("element", element_json element) ]
  | Typed.Option_array (element, shape) ->
      `Assoc [ ("kind", `String "option_array");
               ("element", element_json element); ("shape", shape_json shape) ]

let string_of_axis axis = Typed.string_of_axis axis
let string_of_element element = Typed.string_of_element_type element
let string_of_bound bound = Typed.string_of_bound bound
let string_of_span span = Syntax.string_of_span span

type state = {
  arrays_rev : array_row list;
  bounds_rev : bound_row list;
  guards_rev : guard_row list;
  lookups_rev : lookup_row list;
}

let add_array state (checked : Typed.checked_expr) =
  match array_info checked.Typed.typ with
  | None -> state
  | Some (element, axis, bound) ->
      let span = checked.Typed.source.Syntax.span in
      let array = { span; element; axis; bound } in
      let bound_row = { span; axis; bound } in
      let guards_rev =
        match bound with
        | Typed.Dynamic { guard_id; source; maximum } ->
            { guard_id; source; maximum; axis; span } :: state.guards_rev
        | Typed.Unbounded | Typed.Static _ -> state.guards_rev
      in
      { arrays_rev = array :: state.arrays_rev;
        bounds_rev = bound_row :: state.bounds_rev; guards_rev;
        lookups_rev = state.lookups_rev }

let add_lookup state (checked : Typed.checked_expr) source default =
  match source.Typed.typ with
  | Typed.Keyed_array (key_element, value_element, shape) ->
      let missing_policy =
        match default with
        | None -> Return_option
        | Some checked_default ->
            let element =
              match checked_default.Typed.typ with
              | Typed.Scalar element -> element
              | _ -> value_element
            in
            Explicit_default { element; span = checked_default.Typed.source.Syntax.span }
      in
      let source_path =
        match source.Typed.source.Syntax.node with
        | Syntax.Projection path -> Some path
        | _ -> None
      in
      let lookup =
        { span = checked.Typed.source.Syntax.span; source_path; key_element;
          value_element; axis = shape.Typed.axis; bound = shape.Typed.bound;
          duplicate_policy = Reject_duplicates; missing_policy;
          result_type = checked.Typed.typ }
      in
      { state with lookups_rev = lookup :: state.lookups_rev }
  | _ -> state

let rec visit_expr state (checked : Typed.checked_expr) =
  let state = add_array state checked in
  match checked.Typed.form with
  | Typed.Checked_lookup (source, key, default) ->
      let state = add_lookup state checked source default in
      let state = visit_expr state source in
      let state = visit_expr state key in
      Option.fold ~none:state ~some:(visit_expr state) default
  | Typed.Checked_array_literal values -> List.fold_left visit_expr state values
  | Typed.Checked_int_each value
  | Typed.Checked_credential_each value
  | Typed.Checked_lovelace_of value
  | Typed.Checked_sha256_of value
  | Typed.Checked_reduction (_, value) -> visit_expr state value
  | Typed.Checked_equality_each (left, right)
  | Typed.Checked_equality (left, right)
  | Typed.Checked_mask_where (left, right)
  | Typed.Checked_membership (left, right)
  | Typed.Checked_greater_equal (left, right)
  | Typed.Checked_greater_than (left, right)
  | Typed.Checked_arith (_, left, right)
  | Typed.Checked_boolean_and (left, right)
  | Typed.Checked_boolean_or (left, right) ->
      visit_expr (visit_expr state left) right
  | Typed.Checked_value_view _ -> state
  | Typed.Checked_param _ -> state
  | Typed.Checked_string_literal _
  | Typed.Checked_integer_literal _
  | Typed.Checked_name _
  | Typed.Checked_projection -> state

let of_checked_program checked =
  let state = { arrays_rev = []; bounds_rev = []; guards_rev = []; lookups_rev = [] } in
  let state =
    List.fold_left
      (fun state statement ->
        match statement with
        | Typed.Checked_binding binding -> visit_expr state binding.Typed.value
        | Typed.Checked_require require -> visit_expr state require.Typed.predicate
        | Typed.Checked_require_always_accept _ ->
            (* the enrolled policy states no expression to visit *)
            state
        | Typed.Checked_params _ ->
            (* the parameter block declares; it states no expression *)
            state)
      state checked
  in
  { arrays = List.rev state.arrays_rev;
    bounds = List.rev state.bounds_rev;
    guards = List.rev state.guards_rev;
    lookups = List.rev state.lookups_rev }

let array_json (row : array_row) =
  `Assoc [ ("span", span_json row.span);
           ("element", `String (string_of_element row.element));
           ("axis", axis_json row.axis); ("bound", bound_json row.bound) ]

let bound_row_json (row : bound_row) =
  `Assoc [ ("span", span_json row.span); ("axis", axis_json row.axis);
           ("bound", bound_json row.bound) ]

let guard_json (row : guard_row) =
  `Assoc [ ("guard_id", `String row.guard_id); ("source", `String row.source);
           ("maximum", `String (Z.to_string row.maximum));
           ("axis", axis_json row.axis); ("span", span_json row.span) ]

let missing_policy_json = function
  | Return_option -> `Assoc [ ("kind", `String "return_option") ]
  | Explicit_default { element; span } ->
      `Assoc [ ("kind", `String "explicit_default");
               ("element", `String (string_of_element element));
               ("span", span_json span) ]

let lookup_json (row : lookup_row) =
  `Assoc [ ("span", span_json row.span);
           ("source_path", (match row.source_path with
             | None -> `Null
             | Some path -> `List (List.map (fun part -> `String part) path)));
           ("key_element", `String (string_of_element row.key_element));
           ("value_element", `String (string_of_element row.value_element));
           ("axis", axis_json row.axis); ("bound", bound_json row.bound);
           ("duplicate_policy", `String "reject_duplicates");
           ("missing_policy", missing_policy_json row.missing_policy);
           ("result_type", type_json row.result_type) ]

let to_compact_json object_ =
  J.to_string
    (`Assoc [ ("arrays", `List (List.map array_json object_.arrays));
             ("bounds", `List (List.map bound_row_json object_.bounds));
             ("guards", `List (List.map guard_json object_.guards));
             ("lookups", `List (List.map lookup_json object_.lookups)) ])

let to_text object_ =
  let lines title render rows =
    title :: List.map (fun row -> "- " ^ render row) rows
  in
  let array_line (row : array_row) =
    Printf.sprintf "span=%s element=%s axis=%s bound=%s"
      (string_of_span row.span) (string_of_element row.element)
      (string_of_axis row.axis) (string_of_bound row.bound)
  in
  let bound_line (row : bound_row) =
    Printf.sprintf "span=%s axis=%s bound=%s"
      (string_of_span row.span) (string_of_axis row.axis)
      (string_of_bound row.bound)
  in
  let guard_line (row : guard_row) =
    Printf.sprintf "id=%s source=%s maximum=%s axis=%s span=%s"
      row.guard_id row.source (Z.to_string row.maximum)
      (string_of_axis row.axis) (string_of_span row.span)
  in
  let lookup_line (row : lookup_row) =
    let path =
      match row.source_path with
      | None -> "<none>"
      | Some path -> String.concat "." path
    in
    let missing =
      match row.missing_policy with
      | Return_option -> "return-option"
      | Explicit_default { element; span } ->
          Printf.sprintf "explicit-default(%s at %s)"
            (string_of_element element) (string_of_span span)
    in
    Printf.sprintf
      "span=%s source=%s key=%s value=%s axis=%s bound=%s duplicate=reject-duplicates missing=%s result=%s"
      (string_of_span row.span) path (string_of_element row.key_element)
      (string_of_element row.value_element) (string_of_axis row.axis)
      (string_of_bound row.bound) missing (Typed.string_of_type row.result_type)
  in
  String.concat "\n"
    ("karda-compatibility" ::
     lines "arrays:" array_line object_.arrays @
     lines "bounds:" bound_line object_.bounds @
     lines "guards:" guard_line object_.guards @
     lines "lookups:" lookup_line object_.lookups)

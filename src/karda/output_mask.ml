module T = Typed
module S = Syntax

let bad span message =
  Error { T.code = "KARD-E2310"; span; message }

let span_equal left right =
  left.S.start_pos = right.S.start_pos && left.S.end_pos = right.S.end_pos

let same_projection_source path (left : S.expr S.located)
    (right : S.expr S.located) =
  span_equal left.S.span right.S.span
  && match left.S.node, right.S.node with
     | S.Projection left_path, S.Projection right_path ->
         left_path = path && right_path = path
     | _ -> false

let same_name_source name (left : S.expr S.located)
    (right : S.expr S.located) =
  span_equal left.S.span right.S.span
  && match left.S.node, right.S.node with
     | S.Name left_name, S.Name right_name ->
         left_name = name && right_name = name
     | _ -> false

let path_expr path span typ expression =
  match expression.T.form, expression.T.source.S.node with
  | T.Checked_projection, S.Projection actual
    when actual = path && span_equal expression.source.span span
         && expression.typ = typ ->
      true
  | _ -> false

let name_expr name span typ expression =
  expression.T.form = T.Checked_name name
  && expression.source.S.node = S.Name name
  && span_equal expression.source.span span
  && expression.typ = typ

let binding_value_span binding =
  binding.T.source_binding.S.node.S.value.S.span

let validate_checked_plan (checked : T.checked_program) =
  match checked with
  | [ T.Checked_binding credentials; T.Checked_binding matches;
      T.Checked_binding selected; T.Checked_binding paid ] ->
      let fail span message = bad span message in
      let credentials_shape =
        match credentials.value.typ with
        | T.Option_array (T.Payment_key_hash, shape)
          when shape.axis = T.Output -> Some shape
        | _ -> None
      in
      let credentials_ok =
        match credentials.source_binding.node.name.node,
              credentials.source_binding.node.value.node,
              credentials.value.source.node,
              credentials.value.form,
              credentials_shape with
        | "credentials", S.Credential_each source_operand,
          S.Credential_each checked_operand,
          T.Checked_credential_each operand,
          Some shape ->
            path_expr [ "tx"; "outputs"; "address" ] source_operand.span
              (T.Shaped_array (T.Address, shape)) operand
            && same_projection_source [ "tx"; "outputs"; "address" ]
                 checked_operand source_operand
            && span_equal credentials.value.source.span
                 (binding_value_span credentials)
        | _ -> false
      in
      let matches_shape =
        match matches.value.typ with
        | T.Shaped_array (T.Boolean, shape) when shape.axis = T.Output -> Some shape
        | T.Array (T.Boolean, T.Output) ->
            Some { T.axis = T.Output; bound = T.Unbounded }
        | _ -> None
      in
      let matches_ok =
        match matches.source_binding.node.name.node,
              matches.source_binding.node.value.node,
              matches.value.source.node, matches.value.form, matches_shape,
              credentials_shape with
        | "matches", S.Equality_each (_source_left, _source_right),
          S.Equality_each (_checked_left, _checked_right),
          T.Checked_equality_each (left, right), Some shape, Some credential_shape ->
            (match matches.source_binding.node.value.node with
             | S.Equality_each (expected_left, expected_right) ->
                 name_expr "credentials" expected_left.span
                   (T.Option_array (T.Payment_key_hash, credential_shape)) left
                 && path_expr [ "datum"; "beneficiary" ] expected_right.span
                      (T.Scalar T.Payment_key_hash) right
                 && (match matches.value.source.node with
                     | S.Equality_each (checked_left, checked_right) ->
                         same_name_source "credentials" checked_left expected_left
                         && same_projection_source [ "datum"; "beneficiary" ]
                              checked_right expected_right
                     | _ -> false)
                 && span_equal right.source.span expected_right.span
                 && shape = credential_shape
             | _ -> false)
        | _ -> false
      in
      let selected_shape =
        match selected.value.typ with
        | T.Shaped_array (T.Value, shape) when shape.axis = T.Output -> Some shape
        | T.Array (T.Value, T.Output) ->
            Some { T.axis = T.Output; bound = T.Unbounded }
        | _ -> None
      in
      let selected_ok =
        match selected.source_binding.node.name.node,
              selected.source_binding.node.value.node,
              selected.value.source.node, selected.value.form, selected_shape,
              matches_shape with
        | "selected", S.Mask_where (source_src, mask_src),
          S.Mask_where (checked_source, checked_mask),
          T.Checked_mask_where (source, mask), Some shape, Some mask_shape ->
            path_expr [ "tx"; "outputs"; "value" ] source_src.span
              (T.Shaped_array (T.Value, shape)) source
            && same_projection_source [ "tx"; "outputs"; "value" ]
                 checked_source source_src
            && name_expr "matches" mask_src.span
                 (T.Shaped_array (T.Boolean, mask_shape)) mask
            && same_name_source "matches" checked_mask mask_src
            && shape = mask_shape
            && span_equal selected.value.source.span (binding_value_span selected)
        | _ -> false
      in
      let paid_ok =
        match paid.source_binding.node.name.node,
              paid.source_binding.node.value.node,
              paid.value.source.node, paid.value.form, selected_shape with
        | "paid", S.Reduction (S.Sum, selected_src),
          S.Reduction (S.Sum, checked_selected),
          T.Checked_reduction (S.Sum, selected), Some shape ->
            name_expr "selected" selected_src.span
          (T.Shaped_array (T.Value, shape))
          selected
            && same_name_source "selected" checked_selected selected_src
            && paid.value.typ = T.Scalar T.Value
            && span_equal paid.value.source.span (binding_value_span paid)
        | _ -> false
      in
      if not credentials_ok then
        fail credentials.value.source.span "credentials checked graph is malformed"
      else if not matches_ok then
        fail matches.value.source.span "matches checked graph is malformed"
      else if not selected_ok then
        fail selected.value.source.span "selected checked graph is malformed"
      else if not paid_ok then
        fail paid.value.source.span "paid checked graph is malformed"
      else if not (span_equal credentials.source_binding.node.value.span
                     credentials.value.source.span
                   && span_equal matches.source_binding.node.value.span
                        matches.value.source.span
                   && span_equal selected.source_binding.node.value.span
                        selected.value.source.span
                   && span_equal paid.source_binding.node.value.span
                        paid.value.source.span) then
        fail paid.value.source.span "checked binding value span is not its source span"
      else Ok ()
  | first :: _ ->
      let span =
        match first with
        | T.Checked_binding binding -> binding.source_binding.span
        | T.Checked_require require -> require.source_require.span
        | T.Checked_require_always_accept message -> message.span
        | T.Checked_params names -> (List.hd names).span
      in
      bad span "output mask plan requires exactly four bindings in canonical order"
  | [] ->
      bad { S.start_pos = { line = 1; column = 1 };
            end_pos = { line = 1; column = 1 } }
        "output mask plan requires exactly four bindings in canonical order"

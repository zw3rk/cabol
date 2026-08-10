module S = Syntax
module T = Typed

type route = Fc01 | Fc03 | Fc05

type recognized = {
  aliases : (string * string) list;
}

let binding = function
  | T.Checked_binding value ->
      Some (value.source_binding.S.node.S.name.S.node, value.value)
  | T.Checked_require _ -> None

let projection path expression =
  expression.T.form = T.Checked_projection
  && match expression.T.source.S.node with
     | S.Projection actual -> actual = path
     | _ -> false

let named aliases role expression =
  match List.assoc_opt role aliases, expression.T.form with
  | Some expected, T.Checked_name actual -> String.equal expected actual
  | _ -> false

let string_literal expected expression =
  match expression.T.form with
  | T.Checked_string_literal actual -> String.equal expected actual
  | _ -> false

let integer_literal expression =
  match expression.T.form with
  | T.Checked_integer_literal _ -> true
  | _ -> false

let nonempty_string_array expression =
  match expression.T.form with
  | T.Checked_array_literal (_ :: values) ->
      List.for_all
        (fun value ->
          match value.T.form with
          | T.Checked_string_literal _ -> true
          | _ -> false)
        values
  | _ -> false

let add aliases role (name, _value) = (role, name) :: aliases

let fc01 checked =
  match checked with
  | [ T.Checked_binding credentials; T.Checked_binding matches;
      T.Checked_binding selected; T.Checked_binding paid;
      T.Checked_binding paid_lovelace; T.Checked_binding paid_enough;
      T.Checked_binding unlocked; T.Checked_binding claim_ok;
      T.Checked_require require ] ->
      let credentials_name, credentials_value =
        (match binding (T.Checked_binding credentials) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases = [ ("credentials", credentials_name) ] in
      let credentials_ok =
        match credentials_value.T.form with
        | T.Checked_credential_each address ->
            projection [ "tx"; "outputs"; "address" ] address
        | _ -> false
      in
      let matches_name, matches_value =
        (match binding (T.Checked_binding matches) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases = add aliases "matches" (matches_name, matches_value) in
      let matches_ok =
        match matches_value.T.form with
        | T.Checked_equality_each (left, right) ->
            named aliases "credentials" left
            && projection [ "datum"; "beneficiary" ] right
        | _ -> false
      in
      let selected_name, selected_value =
        (match binding (T.Checked_binding selected) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases = add aliases "selected" (selected_name, selected_value) in
      let selected_ok =
        match selected_value.T.form with
        | T.Checked_mask_where (source, mask) ->
            projection [ "tx"; "outputs"; "value" ] source
            && named aliases "matches" mask
        | _ -> false
      in
      let paid_name, paid_value =
        (match binding (T.Checked_binding paid) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases = add aliases "paid" (paid_name, paid_value) in
      let paid_ok =
        match paid_value.T.form with
        | T.Checked_reduction (S.Sum, operand) -> named aliases "selected" operand
        | _ -> false
      in
      let paid_lovelace_name, paid_lovelace_value =
        (match binding (T.Checked_binding paid_lovelace) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases =
        add aliases "paid_lovelace" (paid_lovelace_name, paid_lovelace_value)
      in
      let paid_lovelace_ok =
        match paid_lovelace_value.T.form with
        | T.Checked_lovelace_of operand -> named aliases "paid" operand
        | _ -> false
      in
      let paid_enough_name, paid_enough_value =
        (match binding (T.Checked_binding paid_enough) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases = add aliases "paid_enough" (paid_enough_name, paid_enough_value) in
      let paid_enough_ok =
        match paid_enough_value.T.form with
        | T.Checked_greater_equal (left, right) ->
            named aliases "paid_lovelace" left
            && projection [ "datum"; "amount" ] right
        | _ -> false
      in
      let unlocked_name, unlocked_value =
        (match binding (T.Checked_binding unlocked) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases = add aliases "unlocked" (unlocked_name, unlocked_value) in
      let unlocked_ok =
        match unlocked_value.T.form with
        | T.Checked_greater_equal (left, right) ->
            projection [ "tx"; "validity"; "from" ] left
            && projection [ "datum"; "deadline" ] right
        | _ -> false
      in
      let claim_ok_name, claim_ok_value =
        (match binding (T.Checked_binding claim_ok) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases = add aliases "claim_ok" (claim_ok_name, claim_ok_value) in
      let claim_ok_form =
        match claim_ok_value.T.form with
        | T.Checked_boolean_and (left, right) ->
            named aliases "paid_enough" left && named aliases "unlocked" right
        | _ -> false
      in
      if credentials_ok && matches_ok && selected_ok && paid_ok
         && paid_lovelace_ok && paid_enough_ok && unlocked_ok && claim_ok_form
         && require.source_require.S.node.S.message.S.node <> ""
         && named aliases "claim_ok" require.predicate
      then Some { aliases }
      else None
  | _ -> None

let fc03 checked =
  match checked with
  | [ T.Checked_binding authorized; T.Checked_binding signed;
      T.Checked_binding votes; T.Checked_binding count;
      T.Checked_binding enough; T.Checked_require require ] ->
      let authorized_name, authorized_value =
        (match binding (T.Checked_binding authorized) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases = [ ("authorized", authorized_name) ] in
      let authorized_ok = nonempty_string_array authorized_value in
      let signed_name, signed_value =
        (match binding (T.Checked_binding signed) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases = add aliases "signed" (signed_name, signed_value) in
      let signed_ok =
        match signed_value.T.form with
        | T.Checked_membership (needle, haystack) ->
            named aliases "authorized" needle
            && projection [ "tx"; "signatories" ] haystack
        | _ -> false
      in
      let votes_name, votes_value =
        (match binding (T.Checked_binding votes) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases = add aliases "votes" (votes_name, votes_value) in
      let votes_ok =
        match votes_value.T.form with
        | T.Checked_int_each operand -> named aliases "signed" operand
        | _ -> false
      in
      let count_name, count_value =
        (match binding (T.Checked_binding count) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases = add aliases "count" (count_name, count_value) in
      let count_ok =
        match count_value.T.form with
        | T.Checked_reduction (S.Sum, operand) -> named aliases "votes" operand
        | _ -> false
      in
      let enough_name, enough_value =
        (match binding (T.Checked_binding enough) with
         | Some value -> value
         | None -> assert false)
      in
      let aliases = add aliases "enough" (enough_name, enough_value) in
      let enough_ok =
        match enough_value.T.form with
        | T.Checked_greater_equal (left, right) ->
            named aliases "count" left && integer_literal right
        | _ -> false
      in
      if authorized_ok && signed_ok && votes_ok && count_ok && enough_ok
         && require.source_require.S.node.S.message.S.node <> ""
         && named aliases "enough" require.predicate
      then Some { aliases }
      else None
  | _ -> None

let boolean_and aliases left_role right_role expression =
  match expression.T.form with
  | T.Checked_boolean_and (left, right) ->
      named aliases left_role left && named aliases right_role right
  | _ -> false

let boolean_or aliases left_role right_role expression =
  match expression.T.form with
  | T.Checked_boolean_or (left, right) ->
      named aliases left_role left && named aliases right_role right
  | _ -> false

let action literal expression =
  match expression.T.form with
  | T.Checked_equality (left, right) ->
      projection [ "redeemer"; "action" ] left
      && string_literal literal right
  | _ -> false

let fc05 checked =
  match checked with
  | [ T.Checked_binding credentials; T.Checked_binding matches;
      T.Checked_binding selected; T.Checked_binding paid;
      T.Checked_binding paid_lovelace; T.Checked_binding beneficiary_signed;
      T.Checked_binding custodian_signed; T.Checked_binding paid_enough;
      T.Checked_binding unlocked; T.Checked_binding claim_ok;
      T.Checked_binding claim_action; T.Checked_binding cancel_action;
      T.Checked_binding claim_selected; T.Checked_binding cancel_selected;
      T.Checked_binding authorized; T.Checked_require require ] ->
      let value_of statement =
        match binding statement with
        | Some value -> value
        | None -> assert false
      in
      let credentials_name, credentials_value = value_of (T.Checked_binding credentials) in
      let aliases = [ ("credentials", credentials_name) ] in
      let credentials_ok =
        match credentials_value.T.form with
        | T.Checked_credential_each address ->
            projection [ "tx"; "outputs"; "address" ] address
        | _ -> false
      in
      let matches_name, matches_value = value_of (T.Checked_binding matches) in
      let aliases = add aliases "matches" (matches_name, matches_value) in
      let matches_ok =
        match matches_value.T.form with
        | T.Checked_equality_each (left, right) ->
            named aliases "credentials" left
            && projection [ "datum"; "beneficiary" ] right
        | _ -> false
      in
      let selected_name, selected_value = value_of (T.Checked_binding selected) in
      let aliases = add aliases "selected" (selected_name, selected_value) in
      let selected_ok =
        match selected_value.T.form with
        | T.Checked_mask_where (source, mask) ->
            projection [ "tx"; "outputs"; "value" ] source
            && named aliases "matches" mask
        | _ -> false
      in
      let paid_name, paid_value = value_of (T.Checked_binding paid) in
      let aliases = add aliases "paid" (paid_name, paid_value) in
      let paid_ok =
        match paid_value.T.form with
        | T.Checked_reduction (S.Sum, operand) -> named aliases "selected" operand
        | _ -> false
      in
      let paid_lovelace_name, paid_lovelace_value =
        value_of (T.Checked_binding paid_lovelace)
      in
      let aliases = add aliases "paid_lovelace" (paid_lovelace_name, paid_lovelace_value) in
      let paid_lovelace_ok =
        match paid_lovelace_value.T.form with
        | T.Checked_lovelace_of operand -> named aliases "paid" operand
        | _ -> false
      in
      let beneficiary_signed_name, beneficiary_signed_value =
        value_of (T.Checked_binding beneficiary_signed)
      in
      let aliases =
        add aliases "beneficiary_signed"
          (beneficiary_signed_name, beneficiary_signed_value)
      in
      let beneficiary_signed_ok =
        match beneficiary_signed_value.T.form with
        | T.Checked_membership (left, right) ->
            projection [ "datum"; "beneficiary" ] left
            && projection [ "tx"; "signatories" ] right
        | _ -> false
      in
      let custodian_signed_name, custodian_signed_value =
        value_of (T.Checked_binding custodian_signed)
      in
      let aliases =
        add aliases "custodian_signed" (custodian_signed_name, custodian_signed_value)
      in
      let custodian_signed_ok =
        match custodian_signed_value.T.form with
        | T.Checked_membership (left, right) ->
            projection [ "datum"; "custodian" ] left
            && projection [ "tx"; "signatories" ] right
        | _ -> false
      in
      let paid_enough_name, paid_enough_value = value_of (T.Checked_binding paid_enough) in
      let aliases = add aliases "paid_enough" (paid_enough_name, paid_enough_value) in
      let paid_enough_ok =
        match paid_enough_value.T.form with
        | T.Checked_greater_equal (left, right) ->
            named aliases "paid_lovelace" left
            && projection [ "datum"; "amount" ] right
        | _ -> false
      in
      let unlocked_name, unlocked_value = value_of (T.Checked_binding unlocked) in
      let aliases = add aliases "unlocked" (unlocked_name, unlocked_value) in
      let unlocked_ok =
        match unlocked_value.T.form with
        | T.Checked_greater_equal (left, right) ->
            projection [ "tx"; "validity"; "from" ] left
            && projection [ "datum"; "deadline" ] right
        | _ -> false
      in
      let claim_ok_name, claim_ok_value = value_of (T.Checked_binding claim_ok) in
      let aliases = add aliases "claim_ok" (claim_ok_name, claim_ok_value) in
      let claim_ok_ok =
        match claim_ok_value.T.form with
        | T.Checked_boolean_and (left, right) ->
            (match left.T.form with
             | T.Checked_boolean_and (left_left, left_right) ->
                 named aliases "beneficiary_signed" left_left
                 && named aliases "unlocked" left_right
             | _ -> false)
            && named aliases "paid_enough" right
        | _ -> false
      in
      let claim_action_name, claim_action_value = value_of (T.Checked_binding claim_action) in
      let aliases = add aliases "claim_action" (claim_action_name, claim_action_value) in
      let cancel_action_name, cancel_action_value = value_of (T.Checked_binding cancel_action) in
      let aliases = add aliases "cancel_action" (cancel_action_name, cancel_action_value) in
      let claim_selected_name, claim_selected_value =
        value_of (T.Checked_binding claim_selected)
      in
      let aliases = add aliases "claim_selected" (claim_selected_name, claim_selected_value) in
      let cancel_selected_name, cancel_selected_value =
        value_of (T.Checked_binding cancel_selected)
      in
      let aliases =
        add aliases "cancel_selected" (cancel_selected_name, cancel_selected_value)
      in
      let authorized_name, authorized_value = value_of (T.Checked_binding authorized) in
      let aliases = add aliases "authorized" (authorized_name, authorized_value) in
      let claim_selected_ok =
        boolean_and aliases "claim_action" "claim_ok" claim_selected_value
      in
      let cancel_selected_ok =
        boolean_and aliases "cancel_action" "custodian_signed" cancel_selected_value
      in
      let authorized_ok =
        boolean_or aliases "claim_selected" "cancel_selected" authorized_value
      in
      if credentials_ok && matches_ok && selected_ok && paid_ok
         && paid_lovelace_ok && beneficiary_signed_ok && custodian_signed_ok
         && paid_enough_ok && unlocked_ok && claim_ok_ok
         && action "CLAIM" claim_action_value
         && action "CANCEL" cancel_action_value
         && claim_selected_ok && cancel_selected_ok && authorized_ok
         && require.source_require.S.node.S.message.S.node <> ""
         && named aliases "authorized" require.predicate
      then Some { aliases }
      else None
  | _ -> None

let recognize route checked =
  match route with
  | Fc01 -> fc01 checked
  | Fc03 -> fc03 checked
  | Fc05 -> fc05 checked

let schema route =
  match route with
  | Fc01 ->
      T.fc01_scalar_schema ~guard_id:"karda-semantic-specialization"
        ~source:"tx.outputs length" ~maximum:(Z.of_int 8)
  | Fc03 ->
      T.fc03_schema ~guard_id:"karda-semantic-specialization"
        ~source:"tx.signatories length" ~maximum:(Z.of_int 8)
  | Fc05 ->
      T.fc05_schema ~output_guard_id:"karda-semantic-specialization-outputs"
        ~signer_guard_id:"karda-semantic-specialization-signers"
        ~output_source:"tx.outputs length" ~signer_source:"tx.signatories length"
        ~output_maximum:(Z.of_int 8) ~signer_maximum:(Z.of_int 8)

let checked_for route program =
  match schema route with
  | Error _ -> None
  | Ok schema ->
      match T.check_program ~schema program with
      | Error _ -> None
      | Ok checked -> Some checked

let classify program =
  let try_route route =
    match checked_for route program with
    | Some checked ->
        (match recognize route checked with
         | Some _ -> Some route
         | None -> None)
    | None -> None
  in
  match try_route Fc01 with
  | Some _ as route -> route
  | None ->
      (match try_route Fc03 with
       | Some _ as route -> route
       | None -> try_route Fc05)

let canonical_name aliases actual =
  match List.find_opt (fun (_, name) -> String.equal actual name) aliases with
  | Some (role, _) -> role
  | None -> actual

let canonical_axis aliases = function
  | T.Declared_row actual -> T.Declared_row (canonical_name aliases actual)
  | axis -> axis

let canonical_shape aliases (shape : T.shape) =
  { shape with axis = canonical_axis aliases shape.axis }

let canonical_type aliases = function
  | T.Scalar _ as typ -> typ
  | T.Array (element, axis) -> T.Array (element, canonical_axis aliases axis)
  | T.Shaped_array (element, shape) ->
      T.Shaped_array (element, canonical_shape aliases shape)
  | T.Keyed_array (key, value, shape) ->
      T.Keyed_array (key, value, canonical_shape aliases shape)
  | T.Option _ as typ -> typ
  | T.Option_array (element, shape) ->
      T.Option_array (element, canonical_shape aliases shape)

let rec normalize_expr aliases (expression : T.checked_expr) =
  let form =
    match expression.T.form with
    | T.Checked_string_literal _ | T.Checked_integer_literal _
    | T.Checked_projection -> expression.T.form
    | T.Checked_array_literal values ->
        T.Checked_array_literal (List.map (normalize_expr aliases) values)
    | T.Checked_name actual -> T.Checked_name (canonical_name aliases actual)
    | T.Checked_int_each value -> T.Checked_int_each (normalize_expr aliases value)
    | T.Checked_credential_each value ->
        T.Checked_credential_each (normalize_expr aliases value)
    | T.Checked_lovelace_of value ->
        T.Checked_lovelace_of (normalize_expr aliases value)
    | T.Checked_equality_each (left, right) ->
        T.Checked_equality_each
          (normalize_expr aliases left, normalize_expr aliases right)
    | T.Checked_equality (left, right) ->
        T.Checked_equality
          (normalize_expr aliases left, normalize_expr aliases right)
    | T.Checked_mask_where (source, mask) ->
        T.Checked_mask_where
          (normalize_expr aliases source, normalize_expr aliases mask)
    | T.Checked_reduction (kind, value) ->
        T.Checked_reduction (kind, normalize_expr aliases value)
    | T.Checked_membership (left, right) ->
        T.Checked_membership
          (normalize_expr aliases left, normalize_expr aliases right)
    | T.Checked_greater_equal (left, right) ->
        T.Checked_greater_equal
          (normalize_expr aliases left, normalize_expr aliases right)
    | T.Checked_boolean_and (left, right) ->
        T.Checked_boolean_and
          (normalize_expr aliases left, normalize_expr aliases right)
    | T.Checked_boolean_or (left, right) ->
        T.Checked_boolean_or
          (normalize_expr aliases left, normalize_expr aliases right)
    | T.Checked_lookup (source, key, default) ->
        T.Checked_lookup
          (normalize_expr aliases source, normalize_expr aliases key,
           Option.map (normalize_expr aliases) default)
  in
  { expression with form; typ = canonical_type aliases expression.T.typ }

let normalize_source_binding aliases (binding : T.checked_binding) =
  let source_binding = binding.T.source_binding in
  let source = source_binding.S.node in
  let canonical = canonical_name aliases source.S.name.S.node in
  let source_binding =
    { source_binding with
      node = { source with name = { source.name with node = canonical } } }
  in
  { T.source_binding; value = normalize_expr aliases binding.T.value }

let normalize_checked route checked =
  match recognize route checked with
  | None -> None
  | Some recognized ->
      Some
        (List.map
           (function
             | T.Checked_binding binding ->
                 T.Checked_binding (normalize_source_binding recognized.aliases binding)
             | T.Checked_require require ->
                 T.Checked_require
                   { require with predicate = normalize_expr recognized.aliases require.T.predicate })
           checked)

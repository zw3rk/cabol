module S = Syntax
module T = Typed

type route = Fc01 | Fc03 | Fc05

type recognized = {
  aliases : (string * string) list;
}

let terminal_require checked =
  match List.rev checked with
  | T.Checked_require require :: rest
    when List.for_all
           (function
             | T.Checked_binding _ | T.Checked_params _ -> true
             | T.Checked_require _ | T.Checked_require_always_accept _ -> false)
           rest ->
      Some
        (require,
         List.filter_map
           (function T.Checked_binding binding -> Some binding | _ -> None)
           (List.rev rest))
  | _ -> None

let bind option f =
  match option with
  | None -> None
  | Some value -> f value

let pick aliases role candidates predicate =
  let used actual = List.exists (fun (_, name) -> String.equal actual name) aliases in
  let matches =
    List.filter
      (fun candidate ->
        let name = candidate.T.source_binding.S.node.S.name.S.node in
        not (used name) && predicate aliases candidate.T.value)
      candidates
  in
  let choose = function
    | [ candidate ] -> Some candidate
    | many ->
        (* Near-miss FC05 actions both satisfy [action_any]. Prefer a binding
           whose source name is the role when present; otherwise take the
           first unused match so renamed aliases still classify in order. *)
        (match
           List.find_opt
             (fun candidate ->
               String.equal role
                 candidate.T.source_binding.S.node.S.name.S.node)
             many
         with
         | Some _ as hit -> hit
         | None -> (match many with candidate :: _ -> Some candidate | [] -> None))
  in
  match choose matches with
  | Some candidate ->
      Some
        (candidate,
         (role, candidate.T.source_binding.S.node.S.name.S.node) :: aliases)
  | None -> None

let rec pick_roles aliases candidates = function
  | [] -> Some aliases
  | (role, predicate) :: rest ->
      bind (pick aliases role candidates predicate) (fun (_, aliases) ->
          pick_roles aliases candidates rest)

let projection path expression =
  expression.T.form = T.Checked_projection
  && match expression.T.source.S.node with
     | S.Projection actual -> actual = path
     | _ -> false

let named aliases role expression =
  match List.assoc_opt role aliases, expression.T.form with
  | Some expected, T.Checked_name actual -> String.equal expected actual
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

let fc01 checked =
  match terminal_require checked with
  | Some (require, candidates) when List.length candidates = 8 ->
      bind (pick [] "credentials" candidates (fun _ value ->
          match value.T.form with
          | T.Checked_credential_each address ->
              projection [ "tx"; "outputs"; "address" ] address
          | _ -> false)) (fun (credentials, aliases) ->
      let credentials_ok =
        match credentials.T.value.T.form with
        | T.Checked_credential_each address ->
            projection [ "tx"; "outputs"; "address" ] address
        | _ -> false
      in
      bind (pick aliases "matches" candidates (fun aliases value ->
          match value.T.form with
          | T.Checked_equality_each (left, right) ->
              named aliases "credentials" left
              && projection [ "datum"; "beneficiary" ] right
          | _ -> false)) (fun (matches, aliases) ->
      let matches_ok =
        match matches.T.value.T.form with
        | T.Checked_equality_each (left, right) ->
            named aliases "credentials" left
            && projection [ "datum"; "beneficiary" ] right
        | _ -> false
      in
      bind (pick aliases "selected" candidates (fun aliases value ->
          match value.T.form with
          | T.Checked_mask_where (source, mask) ->
              projection [ "tx"; "outputs"; "value" ] source
              && named aliases "matches" mask
          | _ -> false)) (fun (selected, aliases) ->
      let selected_ok =
        match selected.T.value.T.form with
        | T.Checked_mask_where (source, mask) ->
            projection [ "tx"; "outputs"; "value" ] source
            && named aliases "matches" mask
        | _ -> false
      in
      bind (pick aliases "paid" candidates (fun aliases value ->
          match value.T.form with
          | T.Checked_reduction (S.Sum, operand) -> named aliases "selected" operand
          | _ -> false)) (fun (paid, aliases) ->
      let paid_ok =
        match paid.T.value.T.form with
        | T.Checked_reduction (S.Sum, operand) -> named aliases "selected" operand
        | _ -> false
      in
      bind (pick aliases "paid_lovelace" candidates (fun aliases value ->
          match value.T.form with
          | T.Checked_lovelace_of operand -> named aliases "paid" operand
          | _ -> false)) (fun (paid_lovelace, aliases) ->
      let paid_lovelace_ok =
        match paid_lovelace.T.value.T.form with
        | T.Checked_lovelace_of operand -> named aliases "paid" operand
        | _ -> false
      in
      bind (pick aliases "paid_enough" candidates (fun aliases value ->
          match value.T.form with
          | T.Checked_greater_equal (left, right) ->
              named aliases "paid_lovelace" left
              && projection [ "datum"; "amount" ] right
          | _ -> false)) (fun (paid_enough, aliases) ->
      let paid_enough_ok =
        match paid_enough.T.value.T.form with
        | T.Checked_greater_equal (left, right) ->
            named aliases "paid_lovelace" left
            && projection [ "datum"; "amount" ] right
        | _ -> false
      in
      bind (pick aliases "unlocked" candidates (fun _ value ->
          match value.T.form with
          | T.Checked_greater_equal (left, right) ->
              projection [ "tx"; "validity"; "from" ] left
              && projection [ "datum"; "deadline" ] right
          | _ -> false)) (fun (unlocked, aliases) ->
      let unlocked_ok =
        match unlocked.T.value.T.form with
        | T.Checked_greater_equal (left, right) ->
            projection [ "tx"; "validity"; "from" ] left
            && projection [ "datum"; "deadline" ] right
        | _ -> false
      in
      bind (pick aliases "claim_ok" candidates (fun aliases value ->
          match value.T.form with
          | T.Checked_boolean_and (left, right) ->
              named aliases "paid_enough" left && named aliases "unlocked" right
          | _ -> false)) (fun (claim_ok, aliases) ->
      let claim_ok_form =
        match claim_ok.T.value.T.form with
        | T.Checked_boolean_and (left, right) ->
            named aliases "paid_enough" left && named aliases "unlocked" right
        | _ -> false
      in
      if credentials_ok && matches_ok && selected_ok && paid_ok
         && paid_lovelace_ok && paid_enough_ok && unlocked_ok && claim_ok_form
         && require.source_require.S.node.S.message.S.node <> ""
         && named aliases "claim_ok" require.predicate
      then Some { aliases }
      else None))))))))
  | _ -> None

let fc03 checked =
  match terminal_require checked with
  | Some (require, candidates) when List.length candidates = 5 ->
      bind (pick [] "authorized" candidates (fun _ value -> nonempty_string_array value))
        (fun (authorized, aliases) ->
      let authorized_ok = nonempty_string_array authorized.T.value in
      bind (pick aliases "signed" candidates (fun aliases value ->
          match value.T.form with
          | T.Checked_membership (needle, haystack) ->
              named aliases "authorized" needle
              && projection [ "tx"; "signatories" ] haystack
          | _ -> false)) (fun (signed, aliases) ->
      let signed_ok =
        match signed.T.value.T.form with
        | T.Checked_membership (needle, haystack) ->
            named aliases "authorized" needle
            && projection [ "tx"; "signatories" ] haystack
        | _ -> false
      in
      bind (pick aliases "votes" candidates (fun aliases value ->
          match value.T.form with
          | T.Checked_int_each operand -> named aliases "signed" operand
          | _ -> false)) (fun (votes, aliases) ->
      let votes_ok =
        match votes.T.value.T.form with
        | T.Checked_int_each operand -> named aliases "signed" operand
        | _ -> false
      in
      bind (pick aliases "count" candidates (fun aliases value ->
          match value.T.form with
          | T.Checked_reduction (S.Sum, operand) -> named aliases "votes" operand
          | _ -> false)) (fun (count, aliases) ->
      let count_ok =
        match count.T.value.T.form with
        | T.Checked_reduction (S.Sum, operand) -> named aliases "votes" operand
        | _ -> false
      in
      bind (pick aliases "enough" candidates (fun aliases value ->
          match value.T.form with
          | T.Checked_greater_equal (left, right) ->
              named aliases "count" left && integer_literal right
          | _ -> false)) (fun (enough, aliases) ->
      let enough_ok =
        match enough.T.value.T.form with
        | T.Checked_greater_equal (left, right) ->
            named aliases "count" left && integer_literal right
        | _ -> false
      in
      if authorized_ok && signed_ok && votes_ok && count_ok && enough_ok
         && named aliases "enough" require.predicate
      then Some { aliases }
      else None)))))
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

let action_any expression =
  match expression.T.form with
  | T.Checked_equality (left, right) ->
      projection [ "redeemer"; "action" ] left
      && (match right.T.form with
          | T.Checked_string_literal _ -> true
          | _ -> false)
  | _ -> false

let fc05 checked =
  match terminal_require checked with
  | Some (require, candidates) when List.length candidates = 15 ->
      let roles =
        [ ("credentials", (fun _ value ->
              match value.T.form with
              | T.Checked_credential_each address ->
                  projection [ "tx"; "outputs"; "address" ] address
              | _ -> false));
          ("matches", (fun aliases value ->
              match value.T.form with
              | T.Checked_equality_each (left, right) ->
                  named aliases "credentials" left
                  && projection [ "datum"; "beneficiary" ] right
              | _ -> false));
          ("selected", (fun aliases value ->
              match value.T.form with
              | T.Checked_mask_where (source, mask) ->
                  projection [ "tx"; "outputs"; "value" ] source
                  && named aliases "matches" mask
              | _ -> false));
          ("paid", (fun aliases value ->
              match value.T.form with
              | T.Checked_reduction (S.Sum, operand) -> named aliases "selected" operand
              | _ -> false));
          ("paid_lovelace", (fun aliases value ->
              match value.T.form with
              | T.Checked_lovelace_of operand -> named aliases "paid" operand
              | _ -> false));
          ("beneficiary_signed", (fun _ value ->
              match value.T.form with
              | T.Checked_membership (left, right) ->
                  projection [ "datum"; "beneficiary" ] left
                  && projection [ "tx"; "signatories" ] right
              | _ -> false));
          ("custodian_signed", (fun _ value ->
              match value.T.form with
              | T.Checked_membership (left, right) ->
                  projection [ "datum"; "custodian" ] left
                  && projection [ "tx"; "signatories" ] right
              | _ -> false));
          ("paid_enough", (fun aliases value ->
              match value.T.form with
              | T.Checked_greater_equal (left, right) ->
                  named aliases "paid_lovelace" left
                  && projection [ "datum"; "amount" ] right
              | _ -> false));
          ("unlocked", (fun _ value ->
              match value.T.form with
              | T.Checked_greater_equal (left, right) ->
                  projection [ "tx"; "validity"; "from" ] left
                  && projection [ "datum"; "deadline" ] right
              | _ -> false));
          ("claim_ok", (fun aliases value ->
              match value.T.form with
              | T.Checked_boolean_and (left, right) ->
                  (match left.T.form with
                   | T.Checked_boolean_and (left_left, left_right) ->
                       named aliases "beneficiary_signed" left_left
                       && named aliases "unlocked" left_right
                   | _ -> false)
                  && named aliases "paid_enough" right
              | _ -> false));
          ("claim_action", (fun _ value -> action_any value));
          ("cancel_action", (fun _ value -> action_any value));
          ("claim_selected", (fun aliases value ->
              boolean_and aliases "claim_action" "claim_ok" value));
          ("cancel_selected", (fun aliases value ->
              boolean_and aliases "cancel_action" "custodian_signed" value));
          ("authorized", (fun aliases value ->
              boolean_or aliases "claim_selected" "cancel_selected" value)) ]
      in
      (match pick_roles [] candidates roles with
       | Some aliases
         when require.source_require.S.node.S.message.S.node <> ""
              && named aliases "authorized" require.predicate ->
           Some { aliases }
       | _ -> None)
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
        ~source:"tx.outputs length" ()
  | Fc03 ->
      T.fc03_schema ~guard_id:"karda-semantic-specialization"
        ~source:"tx.signatories length" ()
  | Fc05 ->
      T.fc05_schema ~output_guard_id:"karda-semantic-specialization-outputs"
        ~signer_guard_id:"karda-semantic-specialization-signers"
        ~output_source:"tx.outputs length" ~signer_source:"tx.signatories length"
        ()

let checked_for route program =
  match schema route with
  | Error _ -> None
  | Ok schema ->
      match T.check_program ~schema program with
      | Error _ -> None
      | Ok checked -> Some checked

(** Exact installed classifier: check under each route schema, then recognize.
    Used by {!Surface.canonical_route} and family/Array fallthrough. *)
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

(** Coarse FC01/FC05 prepared-route hint only. Binding cardinality plus
    distinctive projections — no {!Typed.check_program}. The enrolled
    compile path may use this to select one schema before a single check;
    {!classify} remains the exact public classifier. *)
let rec expr_mentions_projection path (expression : S.expr S.located) =
  match expression.S.node with
  | S.Projection actual -> actual = path
  | S.String_literal _ | S.Integer_literal _ | S.Name _ -> false
  | S.Array_literal values -> List.exists (expr_mentions_projection path) values
  | S.Int_each value | S.Credential_each value | S.Lovelace_of value
  | S.Sha256_of value | S.Reduction (_, value) | S.Scan value ->
      expr_mentions_projection path value
  | S.Generic_each (_, values) ->
      List.exists (expr_mentions_projection path) values
  | S.Equality_each (a, b) | S.Mask_where (a, b) | S.Membership (a, b)
  | S.Greater_equal (a, b) | S.Greater_than (a, b)
  | S.Mul (a, b) | S.Div (a, b) | S.Mod (a, b)
  | S.Boolean_and (a, b) | S.Boolean_or (a, b) ->
      expr_mentions_projection path a || expr_mentions_projection path b
  | S.Alignment { left; right; on; missing } ->
      expr_mentions_projection path left || expr_mentions_projection path right
      || expr_mentions_projection path on || expr_mentions_projection path missing
  | S.Value_view _ -> false
  | S.Lookup (a, b, None) ->
      expr_mentions_projection path a || expr_mentions_projection path b
  | S.Lookup (a, b, Some c) ->
      expr_mentions_projection path a || expr_mentions_projection path b
      || expr_mentions_projection path c

let program_mentions_projection path (program : S.program) =
  List.exists
    (fun (statement : S.statement S.located) ->
      match statement.S.node with
      | S.Binding binding -> expr_mentions_projection path binding.S.value
      | S.Require require -> expr_mentions_projection path require.S.predicate
      | S.Purpose _ | S.Params _ | S.Require_always_accept _ -> false)
    program

let syn_binding_count (program : S.program) =
  match List.rev program with
  | { S.node = S.Require _; _ } :: rest
    when List.for_all
           (function
             | { S.node = S.Binding _; _ } -> true
             | _ -> false)
           rest ->
      Some (List.length rest)
  | _ -> None

let classify_coarse program =
  match syn_binding_count program with
  | Some 15
    when program_mentions_projection [ "datum"; "custodian" ] program
         && program_mentions_projection [ "redeemer"; "action" ] program ->
      Some Fc05
  | Some 8
    when not (program_mentions_projection [ "datum"; "custodian" ] program)
         && not (program_mentions_projection [ "redeemer"; "action" ] program)
         && program_mentions_projection [ "datum"; "beneficiary" ] program
         && program_mentions_projection [ "datum"; "amount" ] program
         && program_mentions_projection [ "datum"; "deadline" ] program ->
      Some Fc01
  | Some 5
    when program_mentions_projection [ "tx"; "signatories" ] program
         && not (program_mentions_projection [ "datum"; "beneficiary" ] program)
         && not (program_mentions_projection [ "redeemer"; "action" ] program) ->
      Some Fc03
  | _ -> None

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

let roles = function
  | Fc01 ->
      [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
        "paid_enough"; "unlocked"; "claim_ok" ]
  | Fc03 -> [ "authorized"; "signed"; "votes"; "count"; "enough" ]
  | Fc05 ->
      [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
        "beneficiary_signed"; "custodian_signed"; "paid_enough"; "unlocked";
        "claim_ok"; "claim_action"; "cancel_action"; "claim_selected";
        "cancel_selected"; "authorized" ]

let canonical_checked aliases route checked =
  let find_binding role =
    match List.assoc_opt role aliases with
    | None -> None
    | Some actual ->
        List.find_map
          (function
           | T.Checked_binding binding
             when String.equal actual binding.T.source_binding.S.node.S.name.S.node ->
               Some (T.Checked_binding binding)
           | _ -> None)
          checked
  in
  match List.map (fun role -> find_binding role) (roles route) with
  | bindings when List.for_all Option.is_some bindings ->
      (match List.rev checked with
       | T.Checked_require require :: _ ->
           Some (List.map Option.get bindings @ [ T.Checked_require require ])
       | _ -> None)
  | _ -> None

let rec normalize_expr aliases (expression : T.checked_expr) =
  let form =
    match expression.T.form with
    | T.Checked_string_literal _ | T.Checked_integer_literal _
    | T.Checked_projection -> expression.T.form
    | T.Checked_array_literal values ->
        T.Checked_array_literal (List.map (normalize_expr aliases) values)
    | T.Checked_name actual -> T.Checked_name (canonical_name aliases actual)
    | T.Checked_int_each value -> T.Checked_int_each (normalize_expr aliases value)
    | T.Checked_sha256_of value ->
        T.Checked_sha256_of (normalize_expr aliases value)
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
    | T.Checked_greater_than (left, right) ->
        T.Checked_greater_than
          (normalize_expr aliases left, normalize_expr aliases right)
    | T.Checked_arith (op, left, right) ->
        T.Checked_arith
          (op, normalize_expr aliases left, normalize_expr aliases right)
    | T.Checked_value_view _ -> expression.T.form
    | T.Checked_param _ -> expression.T.form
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
      (match canonical_checked recognized.aliases route checked with
       | None -> None
       | Some ordered ->
           Some
             (List.map
                (function
                  | T.Checked_binding binding ->
                      T.Checked_binding
                        (normalize_source_binding recognized.aliases binding)
                  | T.Checked_require require ->
                      T.Checked_require
                        { require with
                          predicate = normalize_expr recognized.aliases require.T.predicate }
                  | T.Checked_require_always_accept _ as statement ->
                      (* the enrolled policy carries no expression to rename *)
                      statement
                  | T.Checked_params _ as statement ->
                      (* the parameter block carries no expression to rename *)
                      statement)
                ordered))

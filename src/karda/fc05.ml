module S = Syntax
module T = Typed
module I = Array_ir

type checked_plan = {
  source_checked : T.checked_program;
  checked : T.checked_program;
  plan : I.plan;
  source_span : S.span;
  output_maximum : Z.t option;
  signer_maximum : Z.t option;
  source : string;
}

type error = T.error

let point =
  { S.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 } }

let error span message = Error { T.code = "KARD-E2400"; span; message }
let scalar element = T.Scalar element

let first_span = function
  | [] -> point
  | first :: rest ->
      let statement_span (statement : S.statement S.located) = statement.S.span in
      let initial = statement_span first in
      List.fold_left
        (fun (accumulated : S.span) (statement : S.statement S.located) ->
          { S.start_pos = accumulated.start_pos;
            end_pos = (statement_span statement).end_pos })
        initial rest

let named name source typ checked =
  checked.T.source = source
  && checked.typ = typ
  && checked.form = T.Checked_name name

let projected path source typ checked =
  checked.T.source = source
  && checked.typ = typ
  && checked.form = T.Checked_projection
  && match source.S.node with
     | S.Projection actual -> actual = path
     | _ -> false

let binding_ok name (binding : T.checked_binding) =
  binding.source_binding.S.node.S.name.S.node = name
  && binding.source_binding.S.node.S.value = binding.value.T.source
  && binding.source_binding.S.span.start_pos
       = binding.source_binding.S.node.S.name.S.span.start_pos
  && binding.source_binding.S.span.end_pos
       = binding.value.T.source.span.end_pos

let binding_name name = function
  | T.Checked_binding binding
    when binding.source_binding.S.node.S.name.S.node = name -> Some binding
  | _ -> None

let exact_shape element shape = T.Shaped_array (element, shape)

let validate_checked_plan (checked : T.checked_program) =
  match checked with
  | [ T.Checked_binding credentials; T.Checked_binding matches;
      T.Checked_binding selected; T.Checked_binding paid;
      T.Checked_binding paid_lovelace; T.Checked_binding beneficiary_signed;
      T.Checked_binding custodian_signed; T.Checked_binding paid_enough;
      T.Checked_binding unlocked; T.Checked_binding claim_ok;
      T.Checked_binding claim_action; T.Checked_binding cancel_action;
      T.Checked_binding claim_selected; T.Checked_binding cancel_selected;
      T.Checked_binding authorized; T.Checked_require require ] ->
      let bindings =
        [ ("credentials", credentials); ("matches", matches);
          ("selected", selected); ("paid", paid);
          ("paid_lovelace", paid_lovelace);
          ("beneficiary_signed", beneficiary_signed);
          ("custodian_signed", custodian_signed);
          ("paid_enough", paid_enough); ("unlocked", unlocked);
          ("claim_ok", claim_ok); ("claim_action", claim_action);
          ("cancel_action", cancel_action);
          ("claim_selected", claim_selected);
          ("cancel_selected", cancel_selected); ("authorized", authorized) ]
      in
      if not (List.for_all (fun (name, binding) -> binding_ok name binding) bindings) then
        error credentials.source_binding.S.span
          "FC05 checked program contains a forged binding source graph"
      else
        let output_shape =
          match credentials.value.typ with
          | T.Option_array (T.Payment_key_hash, shape)
            when shape.axis = T.Output -> Some shape
          | _ -> None
        in
        let selected_shape =
          match selected.value.typ with
          | T.Shaped_array (T.Value, shape) when shape.axis = T.Output -> Some shape
          | T.Array (T.Value, T.Output) ->
              Some { T.axis = T.Output; bound = T.Unbounded }
          | _ -> None
        in
        let boolean = scalar T.Boolean in
        let pkh = scalar T.Payment_key_hash in
        let output_checks =
          match output_shape, selected_shape with
          | Some credential_shape, Some value_shape
            when credential_shape = value_shape ->
              let address_shape = exact_shape T.Address credential_shape in
              let credentials_ok =
                match credentials.source_binding.S.node.S.value.S.node,
                      credentials.value.form with
                | S.Credential_each address, T.Checked_credential_each checked_address ->
                    projected ["tx"; "outputs"; "address"] address
                      address_shape checked_address
                | _ -> false
              in
              let matches_ok =
                match matches.source_binding.S.node.S.value.S.node,
                      matches.value.form with
                | S.Equality_each (left, right), T.Checked_equality_each (checked_left, checked_right) ->
                    named "credentials" left credentials.value.typ checked_left
                    && projected ["datum"; "beneficiary"] right pkh checked_right
                | _ -> false
              in
              let selected_ok =
                match selected.source_binding.S.node.S.value.S.node,
                      selected.value.form with
                | S.Mask_where (source, mask), T.Checked_mask_where (checked_source, checked_mask) ->
                    projected ["tx"; "outputs"; "value"] source
                      (exact_shape T.Value value_shape) checked_source
                    && named "matches" mask
                         (exact_shape T.Boolean value_shape) checked_mask
                | _ -> false
              in
              let paid_ok =
                match paid.source_binding.S.node.S.value.S.node,
                      paid.value.form with
                | S.Reduction (S.Sum, source), T.Checked_reduction (S.Sum, checked_source) ->
                    named "selected" source (exact_shape T.Value value_shape) checked_source
                    && paid.value.typ = scalar T.Value
                | _ -> false
              in
              credentials_ok && matches_ok && selected_ok && paid_ok
          | _ -> false
        in
        let scalar_binding name typ =
          match name with
          | "paid_lovelace" -> paid_lovelace.value.typ = typ
          | "beneficiary_signed" -> beneficiary_signed.value.typ = typ
          | "custodian_signed" -> custodian_signed.value.typ = typ
          | "paid_enough" -> paid_enough.value.typ = typ
          | "unlocked" -> unlocked.value.typ = typ
          | "claim_ok" -> claim_ok.value.typ = typ
          | "claim_action" -> claim_action.value.typ = typ
          | "cancel_action" -> cancel_action.value.typ = typ
          | "claim_selected" -> claim_selected.value.typ = typ
          | "cancel_selected" -> cancel_selected.value.typ = typ
          | "authorized" -> authorized.value.typ = typ
          | _ -> false
        in
        let paid_lovelace_ok =
          match paid_lovelace.source_binding.S.node.S.value.S.node,
                paid_lovelace.value.form with
          | S.Lovelace_of source, T.Checked_lovelace_of checked_source ->
              named "paid" source (scalar T.Value) checked_source
              && paid_lovelace.value.typ = scalar T.Lovelace
          | _ -> false
        in
        let signers_shape_ok typ =
          match typ with
          | T.Array (T.Payment_key_hash, T.Signer)
          | T.Shaped_array (T.Payment_key_hash, { T.axis = T.Signer; _ }) -> true
          | _ -> false
        in
        let signer_ok' path (binding : T.checked_binding) =
          match binding.source_binding.S.node.S.value.S.node, binding.value.form with
          | S.Membership (left, right), T.Checked_membership (checked_left, checked_right) ->
              projected path left pkh checked_left
              && projected ["tx"; "signatories"] right checked_right.typ checked_right
              && signers_shape_ok checked_right.typ
          | _ -> false
        in
        let paid_enough_ok =
          match paid_enough.source_binding.S.node.S.value.S.node,
                paid_enough.value.form with
          | S.Greater_equal (left, right), T.Checked_greater_equal (checked_left, checked_right) ->
              named "paid_lovelace" left (scalar T.Lovelace) checked_left
              && projected ["datum"; "amount"] right (scalar T.Lovelace) checked_right
              && scalar_binding "paid_enough" boolean
          | _ -> false
        in
        let unlocked_ok =
          match unlocked.source_binding.S.node.S.value.S.node,
                unlocked.value.form with
          | S.Greater_equal (left, right), T.Checked_greater_equal (checked_left, checked_right) ->
              projected ["tx"; "validity"; "from"] left (scalar T.Posix_time) checked_left
              && projected ["datum"; "deadline"] right (scalar T.Posix_time) checked_right
              && scalar_binding "unlocked" boolean
          | _ -> false
        in
        let and2 name left_name right_name (binding : T.checked_binding) =
          match binding.source_binding.S.node.S.value.S.node, binding.value.form with
          | S.Boolean_and (left, right), T.Checked_boolean_and (checked_left, checked_right) ->
              named left_name left boolean checked_left
              && named right_name right boolean checked_right
              && scalar_binding name boolean
          | _ -> false
        in
        let claim_ok_ok =
          match claim_ok.source_binding.S.node.S.value.S.node,
                claim_ok.value.form with
          | S.Boolean_and (left, right), T.Checked_boolean_and (checked_left, checked_right) ->
              (match left.S.node, checked_left.form with
               | S.Boolean_and (left_left, left_right), T.Checked_boolean_and (checked_left_left, checked_left_right) ->
                   named "beneficiary_signed" left_left boolean checked_left_left
                   && named "unlocked" left_right boolean checked_left_right
               | _ -> false)
              && named "paid_enough" right boolean checked_right
              && scalar_binding "claim_ok" boolean
          | _ -> false
        in
        let literal_eq name literal (binding : T.checked_binding) =
          match binding.source_binding.S.node.S.value.S.node, binding.value.form with
          | S.Equality_each (left, right), T.Checked_equality (checked_left, checked_right) ->
              projected ["redeemer"; "action"] left (scalar T.String) checked_left
              && right.S.node = S.String_literal literal
              && checked_right.form = T.Checked_string_literal literal
              && binding.value.typ = boolean
              && scalar_binding name boolean
          | _ -> false
        in
        let action_binding name literal binding = literal_eq name literal binding in
        let selected_ok name action_name guard_name binding =
          and2 name action_name guard_name binding
        in
        let authorized_ok =
          match authorized.source_binding.S.node.S.value.S.node,
                authorized.value.form with
          | S.Boolean_or (left, right), T.Checked_boolean_or (checked_left, checked_right) ->
              named "claim_selected" left boolean checked_left
              && named "cancel_selected" right boolean checked_right
              && scalar_binding "authorized" boolean
          | _ -> false
        in
        let require_ok =
          require.source_require.S.node.S.message.S.node <> ""
          && require.source_require.S.node.S.predicate = require.predicate.T.source
          && require.predicate.typ = boolean
          && named "authorized" require.source_require.S.node.S.predicate
               boolean require.predicate
        in
        let checks =
          [ ("output graph", output_checks);
            ("paid lovelace", paid_lovelace_ok);
            ("beneficiary signer", signer_ok' ["datum"; "beneficiary"] beneficiary_signed);
            ("custodian signer", signer_ok' ["datum"; "custodian"] custodian_signed);
            ("paid lower bound", paid_enough_ok);
            ("validity lower bound", unlocked_ok);
            ("claim guard", claim_ok_ok);
            ("CLAIM action", action_binding "claim_action" "CLAIM" claim_action);
            ("CANCEL action", action_binding "cancel_action" "CANCEL" cancel_action);
            ("claim dispatch", selected_ok "claim_selected" "claim_action" "claim_ok" claim_selected);
            ("cancel dispatch", selected_ok "cancel_selected" "cancel_action" "custodian_signed" cancel_selected);
            ("OR dispatch", authorized_ok); ("terminal require", require_ok) ]
        in
        (match List.find_opt (fun (_, valid) -> not valid) checks with
         | None -> Ok ()
         | Some (name, _) ->
             error require.source_require.S.span
               ("checked program is not the canonical FC05 plan: " ^ name))
  | first :: _ ->
      let span = match first with
        | T.Checked_binding binding -> binding.source_binding.S.span
        | T.Checked_require require -> require.source_require.S.span
        | T.Checked_require_always_accept message -> message.S.span
        | T.Checked_params names -> (List.hd names).S.span
      in
      error span "FC05 plan requires exactly fifteen bindings and one terminal require"
  | [] -> error point
      "FC05 plan requires exactly fifteen bindings and one terminal require"

let compare_operation supplied canonical =
  let rec compare supplied canonical =
    if I.typ supplied <> I.typ canonical || I.span supplied <> I.span canonical then
      error (I.span supplied) "FC05 lowered operation metadata does not match checked source"
    else
      match I.node supplied, I.node canonical with
      | I.Constant left, I.Constant right when left = right -> Ok ()
      | I.Projection left, I.Projection right when left = right -> Ok ()
      | I.Reference left, I.Reference right when left = right -> Ok ()
      | I.Let (ln, lb), I.Let (rn, rb) when ln = rn -> compare lb rb
      | I.Membership_each (la, lb), I.Membership_each (ra, rb)
      | I.Equality_each (la, lb), I.Equality_each (ra, rb)
      | I.Equality (la, lb), I.Equality (ra, rb)
      | I.Mask_where (la, lb), I.Mask_where (ra, rb)
      | I.Greater_equal (la, lb), I.Greater_equal (ra, rb)
      | I.Boolean_and (la, lb), I.Boolean_and (ra, rb)
      | I.Boolean_or (la, lb), I.Boolean_or (ra, rb) ->
          (match compare la ra with Error e -> Error e | Ok () -> compare lb rb)
      | I.Credential_each left, I.Credential_each right
      | I.Lovelace_of left, I.Lovelace_of right
      | I.Bool_to_int_each left, I.Bool_to_int_each right
      | I.Sum left, I.Sum right -> compare left right
      | I.Require (lm, lp), I.Require (rm, rp) when lm = rm -> compare lp rp
      | _ -> error (I.span supplied) "FC05 lowered operation node does not match checked source"
  in
  compare supplied canonical

let compare_operations supplied canonical =
  let rec loop left right =
    match left, right with
    | [], [] -> Ok ()
    | supplied :: _, [] -> error (I.span supplied) "FC05 lowered graph has an extra operation"
    | [], canonical :: _ -> error (I.span canonical) "FC05 lowered graph is missing an operation"
    | supplied :: supplied_rest, canonical :: canonical_rest ->
        (match compare_operation supplied canonical with
         | Error _ as e -> e
         | Ok () -> loop supplied_rest canonical_rest)
  in
  loop supplied canonical

let lower checked =
  Compile_stage_probe.emit Lower_fc05;
  match validate_checked_plan checked with
  | Error _ as error -> error
  | Ok () ->
      let names =
        [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
          "beneficiary_signed"; "custodian_signed"; "paid_enough"; "unlocked";
          "claim_ok"; "claim_action"; "cancel_action"; "claim_selected";
          "cancel_selected"; "authorized" ]
      in
      let find name = List.find_map (binding_name name) checked in
      let rec lower_bindings acc = function
        | [] ->
            (match List.rev checked with
             | T.Checked_require require :: _ ->
                 (match I.lower_checked_expr require.predicate with
                  | Error _ as error -> error
                  | Ok predicate ->
                      let root = I.For_testing.make_operation
                          (I.Require (require.source_require.S.node.S.message.S.node, predicate))
                          require.predicate.typ require.source_require.S.span
                      in
                      Ok (I.For_testing.make_plan ~root
                            ~operations:(List.rev (root :: acc)) ~checked))
             | _ -> error point "FC05 plan has no terminal require")
        | name :: rest ->
            (match find name with
             | None -> error point ("FC05 binding missing: " ^ name)
             | Some binding ->
                 (match I.lower_checked_expr binding.value with
                  | Error _ as error -> error
                  | Ok body ->
                      let operation = I.For_testing.make_operation
                          (I.Let (name, body)) binding.value.typ binding.value.source.span
                      in
                      lower_bindings (operation :: acc) rest))
      in
      lower_bindings [] names

let validate_plan plan =
  match validate_checked_plan (I.checked_program plan) with
  | Error _ as error -> error
  | Ok () ->
      (match lower (I.checked_program plan) with
       | Error _ as error -> error
       | Ok canonical ->
           (match compare_operations (I.operations plan) (I.operations canonical),
                  compare_operation (I.root plan) (I.root canonical) with
            | Ok (), Ok () -> Ok ()
            | Error error, _ | _, Error error -> Error error))

let lower_source ~output_guard_id ~signer_guard_id ~output_source ~signer_source
    ?output_maximum ?signer_maximum source =
  match S.parse source with
  | Error parse -> error parse.span parse.message
  | Ok program ->
      let source_span = first_span program in
      (match T.fc05_schema ~output_guard_id ~signer_guard_id ~output_source
               ~signer_source ?output_maximum ?signer_maximum () with
       | Error schema -> error source_span schema.message
       | Ok schema ->
           (match T.check_program ~schema program with
            | Error checked_error ->
                error checked_error.span checked_error.message
            | Ok checked ->
                let source_checked = checked in
                let checked =
                  match
                    Semantic_specialization.normalize_checked
                      Semantic_specialization.Fc05 checked
                  with
                  | Some normalized -> normalized
                  | None -> checked
                in
                (match validate_checked_plan checked with
                 | Error checked_error -> Error checked_error
                 | Ok () ->
                     (match lower checked with
                      | Error lower_error -> Error lower_error
                      | Ok plan ->
                          Ok { source_checked; checked; plan; source_span; output_maximum;
                               signer_maximum; source }))))

let checked value = value.source_checked
let plan value = value.plan
let source_span value = value.source_span
let source value = value.source

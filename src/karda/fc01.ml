(** Canonical, fixture-only FC01 plan.

    This module is intentionally a narrow graph validator.  It accepts the
    nine ordinary K/APL-style statements used by the finite vesting fixture,
    and it does not encode a policy answer.  [tx.validity.from] is a finite,
    already-normalized fixture scalar; optional/unbounded ledger intervals
    and live ScriptContext decoding are outside this module. *)

module S = Syntax
module T = Typed
module I = Array_ir

let error span message =
  Error { T.code = "KARD-E2400"; span; message }

let source_is expected checked = checked.T.source = expected

let named name source typ checked =
  source_is source checked
  && checked.typ = typ
  && checked.form = T.Checked_name name

let projected path source typ checked =
  source_is source checked
  && checked.typ = typ
  && checked.form = T.Checked_projection
  && match source.S.node with
     | S.Projection actual -> actual = path
     | _ -> false

let scalar element = T.Scalar element

let checked_binding name statement value =
  statement.T.source_binding.S.node.S.name.S.node = name
  && statement.T.source_binding.S.node.S.value = value.T.source
  && statement.T.source_binding.S.span.start_pos
       = statement.T.source_binding.S.node.S.name.S.span.start_pos
  && statement.T.source_binding.S.span.end_pos
       = statement.T.source_binding.S.node.S.value.S.span.end_pos

let exact_shape element shape = T.Shaped_array (element, shape)

let validate_checked_plan (checked : T.checked_program) =
  let fail span message = error span message in
  match checked with
  | [ T.Checked_binding credentials; T.Checked_binding matches;
      T.Checked_binding selected; T.Checked_binding paid;
      T.Checked_binding paid_lovelace; T.Checked_binding paid_enough;
      T.Checked_binding unlocked; T.Checked_binding claim_ok;
      T.Checked_require require ] ->
      let bind name value =
        if checked_binding name value value.value then Ok ()
        else fail value.source_binding.S.span
               (Printf.sprintf "FC01 binding `%s` has a forged source graph" name)
      in
      (match bind "credentials" credentials,
             bind "matches" matches,
             bind "selected" selected,
             bind "paid" paid,
             bind "paid_lovelace" paid_lovelace,
             bind "paid_enough" paid_enough,
             bind "unlocked" unlocked,
             bind "claim_ok" claim_ok with
       | Error e, _, _, _, _, _, _, _ | _, Error e, _, _, _, _, _, _
       | _, _, Error e, _, _, _, _, _ | _, _, _, Error e, _, _, _, _
       | _, _, _, _, Error e, _, _, _ | _, _, _, _, _, Error e, _, _
       | _, _, _, _, _, _, Error e, _ | _, _, _, _, _, _, _, Error e -> Error e
       | Ok (), Ok (), Ok (), Ok (), Ok (), Ok (), Ok (), Ok () ->
           let value_shape =
             match credentials.value.typ with
             | T.Option_array (T.Payment_key_hash, shape)
               when shape.axis = T.Output -> Some shape
             | _ -> None
           in
           let output_value_shape =
             match selected.value.typ with
             | T.Shaped_array (T.Value, shape) when shape.axis = T.Output -> Some shape
             | T.Array (T.Value, T.Output) ->
                 Some { T.axis = T.Output; bound = T.Unbounded }
             | _ -> None
           in
           (match value_shape, output_value_shape with
            | Some credential_shape, Some selected_shape
              when credential_shape = selected_shape ->
                let address_shape = exact_shape T.Address credential_shape in
                let credentials_ok =
                  match credentials.source_binding.S.node.S.value.S.node,
                        credentials.value.form with
                  | S.Credential_each address,
                    T.Checked_credential_each checked_address ->
                      projected [ "tx"; "outputs"; "address" ] address
                        address_shape checked_address
                  | _ -> false
                in
                let matches_ok =
                  match matches.source_binding.S.node.S.value.S.node,
                        matches.value.form with
                  | S.Equality_each (source_left, source_right),
                    T.Checked_equality_each (left, right) ->
                      named "credentials" source_left credentials.value.typ left
                      && projected [ "datum"; "beneficiary" ] source_right
                           (scalar T.Payment_key_hash) right
                  | _ -> false
                in
                let selected_ok =
                  match selected.source_binding.S.node.S.value.S.node,
                        selected.value.form with
                  | S.Mask_where (source, mask),
                    T.Checked_mask_where (checked_source, checked_mask) ->
                      projected [ "tx"; "outputs"; "value" ] source
                        (exact_shape T.Value selected_shape) checked_source
                      && named "matches" mask
                           (exact_shape T.Boolean selected_shape) checked_mask
                  | _ -> false
                in
                let paid_ok =
                  match paid.source_binding.S.node.S.value.S.node,
                        paid.value.form with
                  | S.Reduction (S.Sum, source),
                    T.Checked_reduction (S.Sum, checked_source) ->
                      named "selected" source
                        (exact_shape T.Value selected_shape) checked_source
                      && paid.value.typ = scalar T.Value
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
                let paid_enough_ok =
                  match paid_enough.source_binding.S.node.S.value.S.node,
                        paid_enough.value.form with
                  | S.Greater_equal (source_left, source_right),
                    T.Checked_greater_equal (left, right) ->
                      named "paid_lovelace" source_left (scalar T.Lovelace) left
                      && projected [ "datum"; "amount" ] source_right
                           (scalar T.Lovelace) right
                  | _ -> false
                in
                let unlocked_ok =
                  match unlocked.source_binding.S.node.S.value.S.node,
                        unlocked.value.form with
                  | S.Greater_equal (source_left, source_right),
                    T.Checked_greater_equal (left, right) ->
                      projected [ "tx"; "validity"; "from" ] source_left
                        (scalar T.Posix_time) left
                      && projected [ "datum"; "deadline" ] source_right
                           (scalar T.Posix_time) right
                  | _ -> false
                in
                let claim_ok_ok =
                  match claim_ok.source_binding.S.node.S.value.S.node,
                        claim_ok.value.form with
                  | S.Boolean_and (source_left, source_right),
                    T.Checked_boolean_and (left, right) ->
                      named "paid_enough" source_left (scalar T.Boolean) left
                      && named "unlocked" source_right (scalar T.Boolean) right
                  | _ -> false
                in
                let require_ok =
                  require.source_require.S.node.S.message.S.node <> ""
                  && require.source_require.S.node.S.predicate = require.predicate.T.source
                  && require.predicate.typ = scalar T.Boolean
                  && named "claim_ok"
                       require.source_require.S.node.S.predicate
                       (scalar T.Boolean) require.predicate
                in
                if credentials_ok && matches_ok && selected_ok && paid_ok
                   && paid_lovelace_ok && paid_enough_ok && unlocked_ok
                   && claim_ok_ok && require_ok then Ok ()
                else fail require.source_require.S.span
                       "checked program is not the canonical FC01 plan"
            | _ ->
                fail credentials.value.T.source.S.span
                  "FC01 output projections do not share one bounded shape") )
  | first :: _ ->
      let span = match first with
        | T.Checked_binding binding -> binding.source_binding.S.span
        | T.Checked_require require -> require.source_require.S.span
        | T.Checked_require_always_accept message -> message.S.span
        | T.Checked_params names -> (List.hd names).S.span
      in
      fail span "FC01 plan requires exactly eight bindings and one terminal require"
  | [] ->
      fail { S.start_pos = { line = 1; column = 1 };
             end_pos = { line = 1; column = 1 } }
        "FC01 plan requires exactly eight bindings and one terminal require"

let require_message checked =
  match validate_checked_plan checked with
  | Error _ as error -> error
  | Ok () ->
      (match List.rev checked with
       | T.Checked_require require :: _ ->
           Ok require.source_require.S.node.S.message.S.node
       | _ ->
           error
             { S.start_pos = { line = 1; column = 1 };
               end_pos = { line = 1; column = 1 } }
             "FC01 plan has no terminal require")

let rec compare_operation supplied canonical =
  let mismatch message = error (I.span supplied) message in
  if I.typ supplied <> I.typ canonical then
    mismatch "FC01 lowered operation type does not match its checked term"
  else if I.span supplied <> I.span canonical then
    mismatch "FC01 lowered operation span does not match its checked term"
  else
    match I.node supplied, I.node canonical with
    | I.Constant left, I.Constant right when left = right -> Ok ()
    | I.Projection left, I.Projection right when left = right -> Ok ()
    | I.Reference left, I.Reference right when left = right -> Ok ()
    | I.Let (left_name, left_body), I.Let (right_name, right_body)
      when left_name = right_name -> compare_operation left_body right_body
    | I.Credential_each left, I.Credential_each right
    | I.Lovelace_of left, I.Lovelace_of right
    | I.Bool_to_int_each left, I.Bool_to_int_each right
    | I.Sum left, I.Sum right -> compare_operation left right
    | I.Equality_each (left_a, left_b), I.Equality_each (right_a, right_b)
    | I.Mask_where (left_a, left_b), I.Mask_where (right_a, right_b)
    | I.Greater_equal (left_a, left_b), I.Greater_equal (right_a, right_b)
    | I.Boolean_and (left_a, left_b), I.Boolean_and (right_a, right_b) ->
        (match compare_operation left_a right_a with
         | Error _ as e -> e
         | Ok () -> compare_operation left_b right_b)
    | I.Require (left_message, left_predicate),
      I.Require (right_message, right_predicate)
      when left_message = right_message -> compare_operation left_predicate right_predicate
    | _ -> mismatch "FC01 lowered operation node does not match its checked term"

let compare_operations supplied canonical =
  let rec loop left right =
    match left, right with
    | [], [] -> Ok ()
    | supplied :: _, [] -> error (I.span supplied) "FC01 lowered graph has an extra operation"
    | [], canonical :: _ -> error (I.span canonical) "FC01 lowered graph is missing an operation"
    | supplied :: supplied_rest, canonical :: canonical_rest ->
        (match compare_operation supplied canonical with
         | Error _ as e -> e
         | Ok () -> loop supplied_rest canonical_rest)
  in
  loop supplied canonical

let rec validate_plan (plan : I.plan) =
  match validate_checked_plan (I.checked_program plan) with
  | Error _ as e -> e
  | Ok () ->
      (match lower (I.checked_program plan) with
       | Error _ as e -> e
       | Ok canonical ->
           (match compare_operations (I.operations plan) (I.operations canonical),
                  compare_operation (I.root plan) (I.root canonical) with
            | Ok (), Ok () -> Ok ()
            | Error e, _ | _, Error e -> Error e))

and lower (checked : T.checked_program) =
  Compile_stage_probe.emit Lower_fc01;
  match validate_checked_plan checked with
  | Error _ as e -> e
  | Ok () ->
      let lower_binding name binding =
        match I.lower_checked_expr binding.T.value with
        | Error _ as e -> e
        | Ok body ->
            Ok (I.For_testing.make_operation
                  (I.Let (name, body)) binding.T.value.typ
                  binding.T.value.source.S.span)
      in
      (match checked with
       | [ T.Checked_binding credentials; T.Checked_binding matches;
           T.Checked_binding selected; T.Checked_binding paid;
           T.Checked_binding paid_lovelace; T.Checked_binding paid_enough;
           T.Checked_binding unlocked; T.Checked_binding claim_ok;
           T.Checked_require require ] ->
           let bindings =
             [ ("credentials", credentials); ("matches", matches);
               ("selected", selected); ("paid", paid);
               ("paid_lovelace", paid_lovelace); ("paid_enough", paid_enough);
               ("unlocked", unlocked); ("claim_ok", claim_ok) ]
           in
           let rec lower_all acc = function
             | [] ->
                 (match I.lower_checked_expr require.T.predicate with
                  | Error _ as e -> e
                  | Ok predicate ->
                      let root = I.For_testing.make_operation
                          (I.Require
                             (require.source_require.S.node.S.message.S.node,
                              predicate))
                          require.predicate.typ require.source_require.S.span
                      in
                      Ok (I.For_testing.make_plan ~root
                            ~operations:(List.rev (root :: acc)) ~checked))
             | (name, binding) :: rest ->
                 (match lower_binding name binding with
                  | Error _ as e -> e
                  | Ok operation -> lower_all (operation :: acc) rest)
           in
           lower_all [] bindings
       | _ -> error { S.start_pos = { line = 1; column = 1 };
                      end_pos = { line = 1; column = 1 } }
                 "FC01 plan shape changed during lowering")

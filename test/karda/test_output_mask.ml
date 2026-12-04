open OUnit2
open Cabol_karda

module S = Karda.Syntax
module T = Karda.Typed
module I = Array_ir
module R = Reference
module O = Output_mask

let contains ~needle haystack =
  let needle_length = String.length needle in
  let rec search index =
    index + needle_length <= String.length haystack
    && (String.sub haystack index needle_length = needle
        || search (index + 1))
  in
  needle_length = 0 || search 0

let source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected"

let fixture_bound =
  T.Dynamic { guard_id = "g"; source = "fixture";
              maximum = Z.of_int 3 }

let schema_with_maximum maximum =
  match T.output_mask_schema ~guard_id:"g" ~source:"fixture"
          ~maximum:(Z.of_int maximum) () with
  | Ok schema -> schema
  | Error error -> assert_failure (T.string_of_schema_error error)

let checked_with_maximum maximum =
  match S.parse source with
  | Error error -> assert_failure (S.string_of_parse_error error)
  | Ok program ->
      match T.check_program ~schema:(schema_with_maximum maximum) program with
      | Ok checked -> checked
      | Error error -> assert_failure (T.string_of_error error)

let checked () = checked_with_maximum 3

let assert_span expected span =
  assert_equal ~printer:(fun value -> value) expected (S.string_of_span span)

let test_canonical _ =
  match S.parse source with
  | Error error -> assert_failure (S.string_of_parse_error error)
  | Ok program ->
      assert_equal source (S.pretty program);
      (match program with
       | [ { S.node = S.Binding credentials; _ };
           { S.node = S.Binding matches; _ };
           { S.node = S.Binding selected; _ };
           { S.node = S.Binding paid; _ } ] ->
           assert_span "line 1, column 14-line 1, column 44"
             credentials.value.span;
           assert_span "line 2, column 10-line 2, column 41"
             matches.value.span;
           assert_span "line 3, column 11-line 3, column 41"
             selected.value.span;
           assert_span "line 4, column 7-line 4, column 18" paid.value.span;
           assert_bool "canonical AST operation chain"
             (match credentials.value.node, matches.value.node,
                    selected.value.node, paid.value.node with
              | S.Credential_each { node = S.Projection [ "tx"; "outputs"; "address" ]; _ },
                S.Equality_each
                  ({ node = S.Name "credentials"; _ },
                   { node = S.Projection [ "datum"; "beneficiary" ]; _ }),
                S.Mask_where
                  ({ node = S.Projection [ "tx"; "outputs"; "value" ]; _ },
                   { node = S.Name "matches"; _ }),
                S.Reduction (S.Sum, { node = S.Name "selected"; _ }) -> true
              | _ -> false)
       | _ -> assert_failure "canonical statement layout");
      match S.parse (S.pretty program) with
      | Error error -> assert_failure (S.string_of_parse_error error)
      | Ok reparsed -> assert_equal (S.pretty program) (S.pretty reparsed)

let test_types _ =
  match checked () with
  | [ T.Checked_binding { T.value = credentials; _ };
      T.Checked_binding { T.value = matches; _ };
      T.Checked_binding { T.value = selected; _ };
      T.Checked_binding { T.value = paid; _ } ] ->
      assert_equal "Option<PaymentKeyHash>[output[<= 3 (guard g: fixture)]]"
        (T.string_of_type credentials.typ);
      assert_equal "Boolean[output[<= 3 (guard g: fixture)]]"
        (T.string_of_type matches.typ);
      assert_equal "Value[output[<= 3 (guard g: fixture)]]"
        (T.string_of_type selected.typ);
      assert_equal "Value" (T.string_of_type paid.typ)
  | _ -> assert_failure "expected four canonical bindings"

let test_ir _ =
  let checked_program = checked () in
  match I.lower_output_mask checked_program with
  | Error error -> assert_failure (T.string_of_error error)
  | Ok plan ->
      assert_equal ~msg:"Reference and Array_ir binding values differ"
        [ "let credentials = credential-each";
          "let matches = equality-each";
          "let selected = mask-where";
          "let paid = sum" ]
        (I.operation_sequence plan);
      let operations = I.operations plan in
      (match operations with
       | [ credentials; matches; selected; paid ] ->
          (match I.node credentials, I.node matches, I.node selected, I.node paid with
           | I.Let ("credentials", credentials_body),
             I.Let ("matches", matches_body),
             I.Let ("selected", selected_body),
             I.Let ("paid", paid_body) ->
               (match I.node credentials_body, I.node matches_body,
                      I.node selected_body, I.node paid_body with
                | I.Credential_each address,
                  I.Equality_each (credential, beneficiary),
                  I.Mask_where (values, mask), I.Sum selected_ref ->
                    (match I.node address, I.node credential, I.node beneficiary,
                           I.node values, I.node mask, I.node selected_ref with
                     | I.Projection [ "tx"; "outputs"; "address" ],
                       I.Reference "credentials",
                       I.Projection [ "datum"; "beneficiary" ],
                       I.Projection [ "tx"; "outputs"; "value" ],
                       I.Reference "matches",
                       I.Reference "selected" ->
                         assert_equal
                           (T.Shaped_array
                              (T.Address,
                               { T.axis = T.Output; bound = fixture_bound }))
                           (I.typ address);
                         assert_equal
                           (T.Option_array
                              (T.Payment_key_hash,
                               { T.axis = T.Output; bound = fixture_bound }))
                           (I.typ credential);
                         assert_equal (T.Scalar T.Payment_key_hash)
                           (I.typ beneficiary);
                         assert_equal
                           (T.Shaped_array
                              (T.Value,
                               { T.axis = T.Output; bound = fixture_bound }))
                           (I.typ values);
                         assert_equal
                           (T.Shaped_array
                              (T.Boolean,
                               { T.axis = T.Output; bound = fixture_bound }))
                           (I.typ mask);
                         assert_equal (T.Scalar T.Value) (I.typ paid_body);
                         assert_bool "root is the paid binding"
                           (I.root plan == paid);
                         (match checked_program with
                          | [ T.Checked_binding a; T.Checked_binding b;
                              T.Checked_binding c; T.Checked_binding d ] ->
                              List.iter2
                                (fun operation binding ->
                                  assert_equal binding.T.value.source.span
                                    (I.span operation))
                                operations [ a; b; c; d ]
                          | _ -> assert_failure "checked operation layout");
                     | _ -> assert_failure "IR child nodes are not canonical")
                | _ -> assert_failure "IR operation children are not canonical")
           | _ -> assert_failure "IR top-level lets are not canonical")
       | _ -> assert_failure "IR operation count")
      ;
      let graph =
        String.concat "\n" (List.map I.string_of_operation operations)
      in
      List.iter
        (fun forbidden ->
         assert_bool ("forbidden IR token: " ^ forbidden)
           (not (contains ~needle:forbidden graph)))
        [ "PaidTo"; "paid-to"; "FC01"; "SignerCount" ]

let test_negative_bound _ =
  match T.output_mask_schema ~guard_id:"g" ~source:"fixture" ~maximum:(Z.of_int (-1)) () with
  | Ok _ -> assert_failure "negative output bound must be rejected"
  | Error error -> assert_equal "KARD-E2300" error.code

let parse_expr text =
  match S.parse ("x: " ^ text) with
  | Ok [ { S.node = S.Binding binding; _ } ] -> binding.value
  | Ok _ -> assert_failure "expected one expression"
  | Error error -> assert_failure (S.string_of_parse_error error)

let check_expr schema text : (T.checked_expr, T.error) result =
  match T.check_expr ~schema (parse_expr text) with
  | Ok checked -> Ok checked
  | Error error -> Error error

let assert_type_error schema code text =
  match check_expr schema text with
  | Ok _ -> assert_failure ("accepted invalid expression: " ^ text)
  | Error error ->
      if error.code <> code then
        assert_failure
          (Printf.sprintf "%s: expected %s, got %s" text code error.code);
      assert_bool (text ^ ": type error has a real span")
        (error.span.start_pos.line = 1 && error.span.start_pos.column >= 4)

let dynamic guard_id =
  T.Dynamic { guard_id; source = "outputs length"; maximum = Z.of_int 3 }

let equality_schema () =
  let add schema path element =
   match T.add_projection schema ~path ~element ~axis:T.Output
           ~bound:(dynamic "eq") with
   | Ok schema -> schema
   | Error error -> assert_failure (T.string_of_schema_error error)
  in
  match T.add_scalar_projection T.default_schema
          ~path:[ "datum"; "beneficiary" ]
         ~element:T.Payment_key_hash with
  | Error error -> assert_failure (T.string_of_schema_error error)
  | Ok schema ->
     add (add schema [ "values"; "items" ] T.Payment_key_hash)
       [ "other"; "items" ] T.Integer

let test_schema_isolation_and_scalar_projection _ =
  (match check_expr T.default_schema "datum`beneficiary" with
  | Ok _ -> assert_failure "default schema leaked datum`beneficiary"
  | Error error -> assert_equal "KARD-E2001" error.code);
  let schema =
   match T.add_scalar_projection T.default_schema
           ~path:[ "datum"; "beneficiary" ] ~element:T.Payment_key_hash with
   | Ok schema -> schema
   | Error error -> assert_failure (T.string_of_schema_error error)
  in
  (match T.add_scalar_projection schema
          ~path:[ "datum"; "beneficiary" ] ~element:T.Payment_key_hash with
  | Ok _ -> ()
  | Error error -> assert_failure (T.string_of_schema_error error));
  (match T.add_scalar_projection schema
          ~path:[ "tx"; "outputs"; "value" ] ~element:T.Value with
  | Ok _ -> assert_failure "scalar/array conflict accepted"
  | Error error -> assert_equal "KARD-E2004" error.code);
  (match T.output_mask_schema ~guard_id:"g" ~source:"fixture"
          ~maximum:(Z.of_int 3) () with
  | Error error -> assert_failure (T.string_of_schema_error error)
  | Ok schema ->
      (match check_expr schema "datum`beneficiary" with
       | Ok { T.typ = T.Scalar T.Payment_key_hash; _ } -> ()
       | Ok _ -> assert_failure "beneficiary is not scalar"
       | Error error -> assert_failure (T.string_of_error error)))

let test_equality_and_mask_adversarial_types _ =
  let schema = equality_schema () in
  (* Scalar = matching Output vector is legal broadcast (either order). *)
  (match check_expr schema "datum`beneficiary = values`items" with
   | Ok { T.typ = T.Shaped_array (T.Boolean, { T.axis = T.Output; _ }); _ } ->
       ()
   | Ok checked ->
       assert_failure
         ("unexpected broadcast type " ^ T.string_of_type checked.typ)
   | Error error -> assert_failure (T.string_of_error error));
  (match check_expr schema "values`items = datum`beneficiary" with
   | Ok { T.typ = T.Shaped_array (T.Boolean, { T.axis = T.Output; _ }); _ } ->
       ()
   | Ok checked ->
       assert_failure
         ("unexpected vector=scalar type " ^ T.string_of_type checked.typ)
   | Error error -> assert_failure (T.string_of_error error));
  assert_type_error schema "KARD-E2304" "datum`beneficiary = datum`beneficiary";
  assert_type_error schema "KARD-E2304" "values`items = values`items";
  assert_type_error schema "KARD-E2304" "other`items = datum`beneficiary";
  assert_type_error schema "KARD-E2304" "tx`outputs`value = datum`beneficiary";
  let add schema path element axis bound =
   match T.add_projection schema ~path ~element ~axis ~bound with
   | Ok schema -> schema
   | Error error -> assert_failure (T.string_of_schema_error error)
  in
  (match check_expr T.default_schema "credential' tx`outputs`address" with
   | Ok
       { T.typ =
           T.Option_array
             (T.Payment_key_hash, { T.axis = T.Output; bound = T.Unbounded });
         _ } -> ()
   | Ok checked ->
       assert_failure
         ("unbounded credential' has the wrong type: "
          ^ T.string_of_type checked.typ)
   | Error error -> assert_failure (T.string_of_error error));
  let signer_addresses =
    add T.default_schema [ "signer"; "addresses" ] T.Address T.Signer
      (dynamic "addresses")
  in
  assert_type_error signer_addresses "KARD-E2302"
    "credential' signer`addresses";
  let output_integers =
    add T.default_schema [ "output"; "integers" ] T.Integer T.Output
      (dynamic "integers")
  in
  assert_type_error output_integers "KARD-E2303"
    "credential' output`integers";
  let signer_keys =
    add schema [ "signer"; "keys" ] T.Payment_key_hash T.Signer
      (dynamic "eq")
  in
  assert_type_error signer_keys "KARD-E2304"
    "signer`keys = datum`beneficiary";
  let mask_schema =
   add (add T.default_schema [ "source"; "items" ] T.Value T.Output (dynamic "mask"))
     [ "mask"; "items" ] T.Boolean T.Output (dynamic "mask")
  in
  (match check_expr mask_schema "source`items where mask`items" with
  | Ok { T.typ = T.Shaped_array (T.Value, _); _ } -> ()
  | Ok _ -> assert_failure "valid mask has wrong type"
  | Error error -> assert_failure (T.string_of_error error));
  let reject_mask schema =
   match check_expr schema "source`items where mask`items" with
   | Ok _ -> assert_failure "invalid mask accepted"
   | Error error -> assert_equal "KARD-E2305" error.code
  in
  let mask_schema_with axis bound =
   add (add T.default_schema [ "source"; "items" ] T.Value T.Output (dynamic "mask"))
     [ "mask"; "items" ] T.Boolean axis bound
  in
  reject_mask (mask_schema_with T.Signer (dynamic "mask"));
  reject_mask (mask_schema_with T.Output (dynamic "other"));
  (match check_expr
     (add (add T.default_schema [ "source"; "items" ] T.Value T.Output
             (T.Static (Z.of_int 3)))
        [ "mask"; "items" ] T.Boolean T.Output (T.Static (Z.of_int 3)))
     "source`items where mask`items" with
   | Ok { T.typ = T.Shaped_array (T.Value, _); _ } -> ()
   | Ok _ -> assert_failure "same Static mask has wrong type"
   | Error error -> assert_failure (T.string_of_error error));
  reject_mask
   (add (add T.default_schema [ "source"; "items" ] T.Value T.Output
           (T.Static (Z.of_int 3)))
      [ "mask"; "items" ] T.Boolean T.Output (dynamic "mask"));
  reject_mask
   (add (add T.default_schema [ "source"; "items" ] T.Value T.Output T.Unbounded)
      [ "mask"; "items" ] T.Boolean T.Output (dynamic "mask"))

let test_parser_matrix _ =
  let reject text line column =
   match S.parse text with
   | Ok _ -> assert_failure ("accepted malformed syntax: " ^ text)
   | Error error ->
       assert_equal line error.span.start_pos.line;
       if error.span.start_pos.column <> column then
         assert_failure
           (Printf.sprintf "%s: expected column %d, got %d" text column
              error.span.start_pos.column)
  in
  reject "x: int ' tx`outputs`value" 1 8;
  reject "x: credential ' tx`outputs`address" 1 15;
  reject "x: int' tx`outputs`value =" 1 26;
  reject "x: = tx`outputs`value" 1 6;
  reject "x: tx`outputs`value == 1" 1 21;
  reject "x: tx`outputs`value = = 1" 1 25;
  reject "x: tx`outputs`value where" 1 25;
  reject "x: tx`outputs`value where tx`outputs`value where x" 1 44;
  reject "x: tx`outputs`value +/" 1 21;
  reject "x: tx`outputs`value trailing" 1 21;
  List.iter
   (fun text ->
      match S.parse text with
      | Error error -> assert_failure (S.string_of_parse_error error)
      | Ok program ->
          assert_equal (S.pretty program) (S.pretty (match S.parse (S.pretty program) with
            | Ok reparsed -> reparsed
            | Error error -> assert_failure (S.string_of_parse_error error))))
   [ "x: credential' tx`outputs`address";
     "x: tx`outputs`value = datum`beneficiary";
     "x: tx`outputs`value where tx`outputs`mask";
     "x: +/ tx`outputs`value" ]

let shifted_span span =
  { S.start_pos =
      { span.S.start_pos with column = span.S.start_pos.column + 1 };
    end_pos = { span.S.end_pos with column = span.S.end_pos.column + 1 } }

let test_checked_plan_adversarial _ =
  let credentials, matches, selected, paid =
    match checked () with
    | [ T.Checked_binding credentials; T.Checked_binding matches;
        T.Checked_binding selected; T.Checked_binding paid ] ->
        credentials, matches, selected, paid
    | _ -> assert_failure "canonical checked plan"
  in
  let statement binding = T.Checked_binding binding in
  let canonical =
    [ statement credentials; statement matches; statement selected;
      statement paid ]
  in
  let reject label candidate =
    let check = function
      | Ok _ -> assert_failure (label ^ " accepted")
      | Error error ->
          assert_equal "KARD-E2310" error.T.code;
          assert_bool (label ^ " has a real error span")
            (error.span.start_pos.line > 0 && error.span.start_pos.column > 0)
    in
    check (O.validate_checked_plan candidate);
    check (I.lower_output_mask candidate)
  in
  let change_matches_left change =
    match matches.value.form with
    | T.Checked_equality_each (left, right) ->
        { matches with
          value =
            { matches.value with
              form = T.Checked_equality_each (change left, right) } }
    | _ -> assert_failure "matches checked form"
  in
  let change_paid_operand change =
    match paid.value.form with
    | T.Checked_reduction (S.Sum, operand) ->
        { paid with
          value =
            { paid.value with
              form = T.Checked_reduction (S.Sum, change operand) } }
    | _ -> assert_failure "paid checked form"
  in
  reject "reordered"
    [ statement matches; statement credentials; statement selected;
      statement paid ];
  reject "missing" [ statement credentials; statement matches; statement selected ];
  reject "extra" (canonical @ [ statement paid ]);
  reject "miswired matches"
    [ statement credentials;
      statement
        (change_matches_left (fun left ->
             { left with source = { left.source with node = S.Name "wrong" };
                         form = T.Checked_name "wrong" }));
      statement selected; statement paid ];
  reject "matches child type"
    [ statement credentials;
      statement
        (change_matches_left (fun left ->
             { left with typ = T.Scalar T.Integer }));
      statement selected; statement paid ];
  reject "matches child span"
    [ statement credentials;
      statement
        (change_matches_left (fun left ->
             { left with
               source = { left.source with span = shifted_span left.source.span } }));
      statement selected; statement paid ];
  reject "paid child type"
    [ statement credentials; statement matches; statement selected;
      statement
        (change_paid_operand (fun operand ->
             { operand with typ = T.Scalar T.Value })) ];
  reject "paid child span"
    [ statement credentials; statement matches; statement selected;
      statement
        (change_paid_operand (fun operand ->
             { operand with
               source =
                 { operand.source with span = shifted_span operand.source.span } })) ]

let address payment =
  R.Address
   (Cabol_kernel.Credential.make ~payment ())

let output_environment ~bound addresses values beneficiary =
  let bounded element payload =
   match R.bounded_array ~element ~axis:T.Output ~bound payload with
   | Ok value -> value
   | Error error -> assert_failure (R.string_of_error error)
  in
  match R.of_bindings
         [ ([ "tx"; "outputs"; "address" ],
             bounded T.Address addresses);
           ([ "tx"; "outputs"; "value" ], bounded T.Value values);
           ([ "datum"; "beneficiary" ], R.scalar_payment_key_hash beneficiary) ] with
  | Ok environment -> environment
  | Error error -> assert_failure (R.string_of_error error)

let raw_output_environment addresses values beneficiary =
  match R.of_bindings
          [ ([ "tx"; "outputs"; "address" ], addresses);
            ([ "tx"; "outputs"; "value" ], values);
            ([ "datum"; "beneficiary" ],
             R.scalar_payment_key_hash beneficiary) ] with
  | Ok environment -> environment
  | Error error -> assert_failure (R.string_of_error error)

let value amount =
  Cabol_kernel.Value.of_lovelace
    (Cabol_kernel.Types.Lovelace.of_z (Z.of_int amount))

let assert_reference_error expected = function
  | Ok _ -> assert_failure ("expected reference error " ^ expected)
  | Error error ->
      assert_equal expected error.R.code;
      assert_bool "reference error has a real span"
        (error.span.start_pos.line > 0 && error.span.start_pos.column > 0)

let test_runtime_rejections _ =
  let beneficiary = Cabol_kernel.Types.Pub_key_hash.of_string "beneficiary" in
  let payment = Cabol_kernel.Credential.payment_pubkey beneficiary in
  let address_cell = address payment in
  let output_array element bound payload =
    R.Array { element; axis = T.Output; bound; payload }
  in
  let plan =
    match I.lower_output_mask (checked ()) with
    | Ok plan -> plan
    | Error error -> assert_failure (T.string_of_error error)
  in
  let assert_program_errors reference_code ir_code environment =
    assert_reference_error reference_code
      (R.eval_checked_program_result environment (I.checked_program plan));
    assert_reference_error ir_code (I.evaluate environment plan)
  in
  (match R.bounded_array ~element:T.Address ~axis:T.Output
           ~bound:fixture_bound
           [ address_cell; address_cell; address_cell; address_cell ] with
   | Ok _ -> assert_failure "over-bound output fixture accepted"
   | Error error -> assert_equal "KARD-E2113" error.code);
  let empty_values = output_array T.Value fixture_bound [] in
  assert_program_errors "KARD-E2104" "KARD-E2104"
    (raw_output_environment
       (R.Array { element = T.Address; axis = T.Signer; bound = fixture_bound;
                  payload = [] })
       empty_values beneficiary);
  let other_bound =
    T.Dynamic { guard_id = "other"; source = "fixture";
                maximum = Z.of_int 3 }
  in
  assert_program_errors "KARD-E2112" "KARD-E2112"
    (raw_output_environment
       (output_array T.Address other_bound []) empty_values beneficiary);
  assert_program_errors "KARD-E2105" "KARD-E2305"
    (raw_output_environment
       (output_array T.Address fixture_bound [ address_cell; address_cell ])
       (output_array T.Value fixture_bound [ R.Value (value 1) ]) beneficiary);
  assert_program_errors "KARD-E2103" "KARD-E2103"
    (raw_output_environment
       (output_array T.Address fixture_bound [ R.Integer Z.zero ])
       empty_values beneficiary);
  assert_program_errors "KARD-E2103" "KARD-E2103"
    (raw_output_environment
       (output_array T.Address fixture_bound [ address_cell ])
       (output_array T.Value fixture_bound [ R.Integer Z.zero ]) beneficiary);
  let shape = { T.axis = T.Output; bound = fixture_bound } in
  let name_checked name typ =
    let source = parse_expr name in
    { T.source; typ; form = T.Checked_name name }
  in
  let source_checked = name_checked "source" (T.Shaped_array (T.Value, shape)) in
  let mask_checked = name_checked "mask" (T.Shaped_array (T.Boolean, shape)) in
  let where_checked =
    { T.source = parse_expr "source where mask";
      typ = T.Shaped_array (T.Value, shape);
      form = T.Checked_mask_where (source_checked, mask_checked) }
  in
  let malformed_mask_environment =
    match R.of_bindings
            [ ([ "source" ], output_array T.Value fixture_bound [ R.Value (value 1) ]);
              ([ "mask" ], output_array T.Boolean fixture_bound [ R.Integer Z.zero ]) ]
    with
    | Ok environment -> environment
    | Error error -> assert_failure (R.string_of_error error)
  in
  assert_reference_error "KARD-E2103"
    (R.eval_checked_expr malformed_mask_environment where_checked);
  let selected_checked = name_checked "selected" (T.Shaped_array (T.Value, shape)) in
  let sum_checked =
    { T.source = parse_expr "+/ selected"; typ = T.Scalar T.Value;
      form = T.Checked_reduction (S.Sum, selected_checked) }
  in
  let malformed_sum_environment =
    match R.of_bindings
            [ ([ "selected" ],
               output_array T.Value fixture_bound [ R.Integer Z.one ]) ] with
    | Ok environment -> environment
    | Error error -> assert_failure (R.string_of_error error)
  in
  assert_reference_error "KARD-E2103"
    (R.eval_checked_expr malformed_sum_environment sum_checked)

let binding name result =
  match List.find_opt (fun binding -> binding.R.name = name) result.R.bindings with
  | Some binding -> binding.R.value
  | None -> assert_failure ("missing binding " ^ name)

let assert_runtime_case plan environment expected_bound expected_presence
    expected_matches expected_values =
  let run evaluator =
    match evaluator environment with
    | Ok result -> result
    | Error error -> assert_failure (R.string_of_error error)
  in
  let reference =
    run (fun environment ->
        R.eval_checked_program_result environment (I.checked_program plan))
  in
  let ir = run (fun environment -> I.evaluate environment plan) in
  assert_equal
    (List.map (fun binding -> R.string_of_runtime binding.R.value)
       reference.R.bindings)
    (List.map (fun binding -> R.string_of_runtime binding.R.value) ir.R.bindings);
  assert_equal ~msg:"Reference and Array_ir decisions differ"
    reference.R.decision ir.R.decision;
  let credentials result =
    match binding "credentials" result with
    | R.Option_array array -> List.map Option.is_some array.R.payload
    | _ -> assert_failure "credentials is not an Option_array"
  in
  let matches result =
    match binding "matches" result with
    | R.Array array ->
        List.map
          (function R.Boolean value -> value | _ -> assert_failure "match tag")
          array.R.payload
    | _ -> assert_failure "matches is not an Array"
  in
  let selected result =
    match binding "selected" result with
    | R.Array array ->
        assert_equal expected_bound array.R.bound;
        List.map
          (function R.Value value -> value | _ -> assert_failure "value tag")
          array.R.payload
    | _ -> assert_failure "selected is not an Array"
  in
  let paid result =
    match binding "paid" result with
    | R.Scalar (R.Value value) -> value
    | _ -> assert_failure "paid is not a scalar Value"
  in
  List.iter
    (fun result ->
      assert_equal ~msg:"credentials payload mismatch"
        expected_presence (credentials result);
      assert_equal ~msg:"matches payload mismatch"
        expected_matches (matches result);
      assert_equal ~msg:"selected payload mismatch"
        expected_values (selected result);
      assert_bool "paid is the exact independent Value reduction"
        (Cabol_kernel.Value.equal
           (List.fold_left Cabol_kernel.Value.add Cabol_kernel.Value.zero
              expected_values)
           (paid result)))
    [ reference; ir ]

let test_runtime_fixture_and_differential _ =
  let beneficiary = Cabol_kernel.Types.Pub_key_hash.of_string "beneficiary" in
  let other = Cabol_kernel.Types.Pub_key_hash.of_string "other" in
  let script = Cabol_kernel.Types.Script_hash.of_string "script" in
  let pubkey hash = address (Cabol_kernel.Credential.payment_pubkey hash) in
  let script_address = address (Cabol_kernel.Credential.payment_script script) in
  let plan =
   match I.lower_output_mask (checked ()) with
   | Ok plan -> plan
   | Error error -> assert_failure (T.string_of_error error)
  in
  let run addresses values presence matches selected =
    assert_runtime_case plan
      (output_environment ~bound:fixture_bound addresses
          (List.map (fun v -> R.Value v) values) beneficiary)
      fixture_bound presence matches selected
  in
  run [] [] [] [] [];
  run [ pubkey beneficiary; pubkey beneficiary ] [ value 2; value 5 ]
    [ true; true ] [ true; true ] [ value 2; value 5 ];
  run [ pubkey other; script_address ] [ value 7; value 11 ]
    [ true; false ] [ false; false ] [];
  let mixed_bound =
    T.Dynamic { guard_id = "g"; source = "fixture"; maximum = Z.of_int 4 }
  in
  let mixed_plan =
    match I.lower_output_mask (checked_with_maximum 4) with
    | Ok plan -> plan
    | Error error -> assert_failure (T.string_of_error error)
  in
  assert_runtime_case mixed_plan
    (output_environment ~bound:mixed_bound
        [ pubkey beneficiary; pubkey other; script_address; pubkey beneficiary ]
        (List.map (fun amount -> R.Value (value amount)) [ 1; 2; 3; 4 ])
        beneficiary)
    mixed_bound [ true; true; false; true ] [ true; false; false; true ]
    [ value 1; value 4 ]

let suite =
  "output-mask" >::: [
    "canonical" >:: test_canonical;
    "types" >:: test_types;
    "ir" >:: test_ir;
    "negative-bound" >:: test_negative_bound;
    "schema isolation" >:: test_schema_isolation_and_scalar_projection;
    "equality and mask matrix" >:: test_equality_and_mask_adversarial_types;
    "parser matrix" >:: test_parser_matrix;
    "checked plan adversarial" >:: test_checked_plan_adversarial;
    "runtime rejections" >:: test_runtime_rejections;
    "runtime fixture differential" >:: test_runtime_fixture_and_differential;
  ]

let () = run_test_tt_main suite

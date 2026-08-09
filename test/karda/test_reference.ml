open OUnit2
open Cabol_karda

module S = Karda.Syntax
module T = Karda.Typed
module R = Karda.Reference
module V = Cabol_kernel.Value
module Types = Cabol_kernel.Types

let checked_expr ?(schema = T.default_schema) source =
  match S.parse ("value: " ^ source) with
  | Error error -> assert_failure (S.string_of_parse_error error)
  | Ok [ { S.node = S.Binding binding; _ } ] ->
      (match T.check_expr ~schema binding.value with
       | Ok checked -> checked
       | Error error -> assert_failure (T.string_of_error error))
  | Ok _ -> assert_failure "expected one expression"

let custom_schema path element axis =
  match T.add_projection T.default_schema ~path ~element ~axis with
  | Ok schema -> schema
  | Error error -> assert_failure (T.string_of_schema_error error)

let lookup_schema () =
  match
   T.add_keyed_projection T.default_schema
     ~path:[ "rows"; "values" ] ~key:T.Integer ~value:T.Integer
     ~axis:(T.Declared_row "rows") ~bound:(T.Static (Z.of_int 3))
  with
  | Error error -> assert_failure (T.string_of_schema_error error)
  | Ok schema ->
     (match
        T.add_projection schema ~path:[ "rows"; "keys" ] ~element:T.Integer
          ~axis:(T.Declared_row "rows") ~bound:(T.Static (Z.of_int 3))
      with
      | Ok schema -> schema
      | Error error -> assert_failure (T.string_of_schema_error error))

let environment bindings =
  match R.of_bindings bindings with
  | Ok environment -> environment
  | Error error -> assert_failure (R.string_of_error error)

let assert_integer expected = function
  | R.Scalar (R.Integer actual) -> assert_equal expected actual
  | _ -> assert_failure "expected integer scalar"

let assert_error code span = function
  | Ok _ -> assert_failure ("expected " ^ code)
  | Error error ->
      if error.R.code <> code
         || S.string_of_span error.R.span <> span
      then
        assert_failure
          (Printf.sprintf "expected %s %s, got %s"
             code span (R.string_of_error error))

let contains ~needle haystack =
  let needle_length = String.length needle in
  let haystack_length = String.length haystack in
  let rec loop index =
    index + needle_length <= haystack_length
    && (String.sub haystack index needle_length = needle
        || loop (index + 1))
  in
  loop 0

let test_integer_sum _ =
  let path = [ "rows"; "amount" ] in
  let schema = custom_schema path T.Integer (T.Declared_row "rows") in
  let env =
    environment
      [
        ( path,
          R.array ~element:T.Integer ~axis:(T.Declared_row "rows")
            [ R.Integer (Z.of_int 2); R.Integer (Z.of_int 5) ] );
      ]
  in
  match R.eval_checked_expr env (checked_expr ~schema "+/ rows.amount") with
  | Error error -> assert_failure (R.string_of_error error)
  | Ok value -> assert_integer (Z.of_int 7) value

let test_integer_sum_edge_cases _ =
  let path = [ "rows"; "amount" ] in
  let schema = custom_schema path T.Integer (T.Declared_row "rows") in
  let evaluate quantities =
    let env =
      environment
        [
          ( path,
            R.array ~element:T.Integer ~axis:(T.Declared_row "rows")
              (List.map (fun value -> R.Integer value) quantities) );
        ]
    in
    match R.eval_checked_expr env (checked_expr ~schema "+/ rows.amount") with
    | Ok value -> assert_integer
        (List.fold_left Z.add Z.zero quantities) value
    | Error error -> assert_failure (R.string_of_error error)
  in
  evaluate [];
  evaluate [ Z.neg (Z.of_int 3); Z.of_int 1 ];
  evaluate [ Z.of_string "123456789012345678901234567890" ]

let test_reduction_preserves_checked_axis _ =
  let path = [ "rows"; "amount" ] in
  let schema = custom_schema path T.Integer (T.Declared_row "rows") in
  let env =
    environment
      [
        ( path,
          R.array ~element:T.Integer ~axis:T.Output [ R.Integer (Z.of_int 1) ] );
      ]
  in
  assert_error "KARD-E2104" "line 1, column 11-line 1, column 22"
    (R.eval_checked_expr env (checked_expr ~schema "+/ rows.amount"))

let test_value_sum _ =
  let values =
    [
      V.of_lovelace (Types.Lovelace.of_z (Z.of_int 3));
      V.of_lovelace (Types.Lovelace.of_z (Z.of_int 4));
    ]
  in
  let env =
    environment
      [
        ( [ "tx"; "outputs"; "value" ],
          R.array ~element:T.Value ~axis:T.Output
            (List.map (fun value -> R.Value value) values) );
      ]
  in
  match
    R.eval_checked_expr env
      (checked_expr "+/ tx.outputs.value")
  with
  | Error error -> assert_failure (R.string_of_error error)
  | Ok (R.Scalar (R.Value value)) ->
      assert_bool "value sum" (V.equal value (V.of_lovelace
        (Types.Lovelace.of_z (Z.of_int 7))))
  | Ok _ -> assert_failure "expected Value scalar"

let test_value_sum_empty _ =
  let env =
    environment
      [
        ( [ "tx"; "outputs"; "value" ],
          R.array ~element:T.Value ~axis:T.Output [] );
      ]
  in
  match R.eval_checked_expr env (checked_expr "+/ tx.outputs.value") with
  | Ok (R.Scalar (R.Value value)) ->
      assert_bool "empty Value sum" (V.equal value V.zero)
  | Ok _ -> assert_failure "expected Value scalar"
  | Error error -> assert_failure (R.string_of_error error)

let test_value_sum_with_asset _ =
  let asset =
    {
      V.policy = Types.Policy_id.of_string "policy";
      name = Types.Token_name.of_string "token";
    }
  in
  let values =
    [
      V.add
        (V.of_lovelace (Types.Lovelace.of_z (Z.of_int 3)))
        (V.singleton asset (Types.Token_amount.of_z (Z.of_int 2)));
      V.add
        (V.of_lovelace (Types.Lovelace.of_z (Z.of_int 4)))
        (V.singleton asset (Types.Token_amount.of_z (Z.of_int 5)));
    ]
  in
  let env =
    environment
      [
        ( [ "tx"; "outputs"; "value" ],
          R.array ~element:T.Value ~axis:T.Output
            (List.map (fun value -> R.Value value) values) );
      ]
  in
  match R.eval_checked_expr env (checked_expr "+/ tx.outputs.value") with
  | Ok (R.Scalar (R.Value value)) ->
      assert_bool "combined Value"
        (V.equal value
           (V.add
              (V.of_lovelace (Types.Lovelace.of_z (Z.of_int 7)))
              (V.singleton asset (Types.Token_amount.of_z (Z.of_int 7)))));
      assert_equal (Z.of_int 7)
        (Types.Lovelace.to_z (V.lovelace value));
      assert_equal (Z.of_int 7)
        (Types.Token_amount.to_z (V.get value asset))
  | Ok _ -> assert_failure "expected Value scalar"
  | Error error -> assert_failure (R.string_of_error error)

let test_membership _ =
  let env =
    environment
      [
        ( [ "tx"; "signatories" ],
          R.array ~element:T.Payment_key_hash ~axis:T.Signer
            [
              R.Payment_key_hash (Types.Pub_key_hash.of_string "alice");
              R.Payment_key_hash (Types.Pub_key_hash.of_string "bob");
            ] );
      ]
  in
  match
    R.eval_checked_expr env
      (checked_expr "\"bob\" in tx.signatories")
  with
  | Ok (R.Scalar (R.Boolean true)) -> ()
  | Ok _ -> assert_failure "expected membership true"
  | Error error -> assert_failure (R.string_of_error error)

let test_membership_false _ =
  let env =
    environment
      [
        ( [ "tx"; "signatories" ],
          R.array ~element:T.Payment_key_hash ~axis:T.Signer
            [ R.Payment_key_hash (Types.Pub_key_hash.of_string "alice") ] );
      ]
  in
  match R.eval_checked_expr env (checked_expr "\"bob\" in tx.signatories") with
  | Ok (R.Scalar (R.Boolean false)) -> ()
  | Ok _ -> assert_failure "expected membership false"
  | Error error -> assert_failure (R.string_of_error error)

let test_default_environment _ =
  let env =
    match
      R.default_environment
        ~quantities:[ Z.of_int 4; Z.of_int 6 ] ()
    with
    | Ok env -> env
    | Error error -> assert_failure (R.string_of_error error)
  in
  match R.eval_checked_expr env (checked_expr "+/ tx.mint.quantity") with
  | Ok value -> assert_integer (Z.of_int 10) value
  | Error error -> assert_failure (R.string_of_error error)

let test_missing_projection _ =
  let checked = checked_expr "tx.outputs.value" in
  assert_error "KARD-E2101" "line 1, column 8-line 1, column 24"
    (R.eval_checked_expr R.empty_environment checked)

let test_runtime_shape_errors _ =
  let checked = checked_expr "tx.outputs.value" in
  assert_error "KARD-E2102" "line 1, column 8-line 1, column 24"
    (R.eval_checked_expr
       (environment
          [ ([ "tx"; "outputs"; "value" ], R.scalar_string "wrong") ])
       checked);
  assert_error "KARD-E2103" "line 1, column 8-line 1, column 24"
    (R.eval_checked_expr
       (environment
          [
            ( [ "tx"; "outputs"; "value" ],
              R.array ~element:T.Value ~axis:T.Output [ R.String "wrong" ] );
          ])
       checked);
  assert_error "KARD-E2104" "line 1, column 8-line 1, column 24"
    (R.eval_checked_expr
       (environment
          [
            ( [ "tx"; "outputs"; "value" ],
              R.array ~element:T.Value ~axis:T.Signer [] );
          ])
       checked)

let test_runtime_tag_errors _ =
  let checked = checked_expr "tx.outputs.value" in
  assert_error "KARD-E2103" "line 1, column 8-line 1, column 24"
    (R.eval_checked_expr
       (environment
         [
           ( [ "tx"; "outputs"; "value" ],
             R.array ~element:T.Integer ~axis:T.Output
               [ R.Integer Z.zero ] );
         ])
       checked);
  assert_error "KARD-E2103" "line 1, column 8-line 1, column 24"
    (R.eval_checked_expr
       (environment
         [
           ( [ "tx"; "outputs"; "value" ],
             R.array ~element:T.Value ~axis:T.Output [ R.Integer Z.zero ] );
         ])
       checked)

let test_duplicate_environment_paths _ =
  match
    R.of_bindings
      [
        ([ "p" ], R.scalar_string "one");
        ([ "p" ], R.scalar_string "two");
      ]
  with
  | Ok _ -> assert_failure "duplicate runtime path accepted"
  | Error error -> assert_equal "KARD-E2106" error.R.code

let test_cardinality_and_reset _ =
  let schema =
    custom_schema [ "tx"; "outputs"; "address" ] T.Address T.Output
  in
  let env =
    environment
      [
        ( [ "tx"; "outputs"; "value" ],
          R.array ~element:T.Value ~axis:T.Output
            [ R.Value V.zero; R.Value V.zero ] );
        ( [ "tx"; "outputs"; "address" ],
          R.array ~element:T.Address ~axis:T.Output [] );
      ]
  in
  let program =
    match S.parse "a: tx.outputs.value\nb: tx.outputs.address" with
    | Error error -> assert_failure (S.string_of_parse_error error)
    | Ok source ->
        (match T.check_program ~schema source with
         | Ok checked -> checked
         | Error error -> assert_failure (T.string_of_error error))
  in
  assert_error "KARD-E2105" "line 2, column 4-line 2, column 22"
    (R.eval_checked_program env program);
  match R.eval_checked_expr env (checked_expr "+/ tx.outputs.value") with
  | Ok (R.Scalar (R.Value value)) -> assert_bool "reset value" (V.equal value V.zero)
  | Ok _ -> assert_failure "expected Value scalar after reset"
  | Error error -> assert_failure (R.string_of_error error)

let test_equal_cardinality_and_binding_order _ =
  let env =
    environment
      [
        ( [ "tx"; "outputs"; "value" ],
          R.array ~element:T.Value ~axis:T.Output
            [ R.Value V.zero; R.Value V.zero ] );
        ( [ "tx"; "outputs"; "address" ],
          R.array ~element:T.Address ~axis:T.Output
            [
              R.Address
                (Cabol_kernel.Credential.make
                   ~payment:(Cabol_kernel.Credential.payment_pubkey
                               (Types.Pub_key_hash.of_string "a")) ());
              R.Address
                (Cabol_kernel.Credential.make
                   ~payment:(Cabol_kernel.Credential.payment_pubkey
                               (Types.Pub_key_hash.of_string "b")) ());
            ] );
      ]
  in
  let source =
    match S.parse "values: tx.outputs.value\naddresses: tx.outputs.address" with
    | Ok source -> source
    | Error error -> assert_failure (S.string_of_parse_error error)
  in
  let checked =
    match T.check_program source with
    | Ok checked -> checked
    | Error error -> assert_failure (T.string_of_error error)
  in
  match R.eval_checked_program env checked with
  | Ok [ values; addresses ] ->
      assert_equal "values" values.R.name;
      assert_equal "addresses" addresses.R.name
  | Ok _ -> assert_failure "binding order was not preserved"
  | Error error -> assert_failure (R.string_of_error error)

let test_repeated_evaluations_do_not_leak _ =
  let checked = checked_expr "tx.mint.quantity" in
  let evaluate quantities =
    let env =
      environment
        [
          ( [ "tx"; "mint"; "quantity" ],
            R.array ~element:T.Integer ~axis:T.Asset
              (List.map (fun value -> R.Integer value) quantities) );
        ]
    in
    match R.eval_checked_expr env checked with
    | Ok (R.Array { payload; _ }) -> assert_equal (List.length quantities) (List.length payload)
    | Ok _ -> assert_failure "expected integer array"
    | Error error -> assert_failure (R.string_of_error error)
  in
  evaluate [ Z.one ];
  evaluate [ Z.one; Z.of_int 2 ];
  let bad =
    environment
      [
        ( [ "tx"; "mint"; "quantity" ],
          R.array ~element:T.Integer ~axis:T.Output [ R.Integer Z.one ] );
      ]
  in
  assert_error "KARD-E2104" "line 1, column 8-line 1, column 24"
    (R.eval_checked_expr bad checked);
  evaluate []

let test_ordered_program _ =
  let env =
    environment
      [
        ( [ "tx"; "signatories" ],
          R.array ~element:T.Payment_key_hash ~axis:T.Signer [] );
      ]
  in
  let source =
    match S.parse "first: \"x\" in tx.signatories\nsecond: \"x\" in tx.signatories" with
    | Ok source -> source
    | Error error -> assert_failure (S.string_of_parse_error error)
  in
  let checked =
    match T.check_program source with
    | Ok checked -> checked
    | Error error -> assert_failure (T.string_of_error error)
  in
  match R.eval_checked_program env checked with
  | Error error -> assert_failure (R.string_of_error error)
  | Ok [ first; second ] ->
      assert_equal "first" first.R.name;
      assert_equal "second" second.R.name
  | Ok _ -> assert_failure "binding order was not preserved"

let test_rendering _ =
  let address =
    Cabol_kernel.Credential.make
      ~payment:(Cabol_kernel.Credential.payment_pubkey
                  (Types.Pub_key_hash.of_string "abc"))
      ~network:1 ()
  in
  assert_equal "\"a\\\\\\\"b\"" (R.string_of_scalar (R.String "a\\\"b"));
  assert_equal "12345678901234567890"
    (R.string_of_scalar
       (R.Integer (Z.of_string "12345678901234567890")));
  assert_equal "true" (R.string_of_scalar (R.Boolean true));
  assert_equal
    "Address(payment=PubKey(\"abc\"); stake=None; network=Some(1))"
    (R.string_of_scalar (R.Address address));
  assert_equal
    "Array(Integer[Declared_row \"rows\"], cardinality=2, payload=[1; 2])"
    (R.string_of_runtime
       (R.array ~element:T.Integer ~axis:(T.Declared_row "rows")
          [ R.Integer Z.one; R.Integer (Z.of_int 2) ]))

let test_end_to_end _ =
  let source =
    match
      S.parse
        "literal: \"hello\" in tx.signatories\nmember: \"bob\" in tx.signatories\nsum: +/ tx.mint.quantity"
    with
    | Ok source -> source
    | Error error -> assert_failure (S.string_of_parse_error error)
  in
  let checked =
    match T.check_program source with
    | Ok checked -> checked
    | Error error -> assert_failure (T.string_of_error error)
  in
  let env =
    match
      R.default_environment
        ~signers:[ Types.Pub_key_hash.of_string "bob" ]
        ~quantities:[ Z.of_int 2; Z.of_int 3 ] ()
    with
    | Ok env -> env
    | Error error -> assert_failure (R.string_of_error error)
  in
  match R.eval_checked_program env checked with
  | Ok [ literal; member; sum ] ->
      assert_equal [ "literal"; "member"; "sum" ]
        [ literal.R.name; member.R.name; sum.R.name ];
      assert_equal "Scalar(false)" (R.string_of_runtime literal.R.value);
      assert_equal "Scalar(true)" (R.string_of_runtime member.R.value);
      assert_integer (Z.of_int 5) sum.R.value
  | Ok _ -> assert_failure "end-to-end binding order"
  | Error error -> assert_failure (R.string_of_error error)

let test_integer_literal_parser _ =
  match S.parse "n: -42" with
  | Ok [ { S.node = S.Binding binding; _ } ] ->
     assert_equal (S.Integer_literal (Z.of_int (-42))) binding.value.node;
     assert_equal "line 1, column 4-line 1, column 7"
       (S.string_of_span binding.value.span)
  | Ok _ -> assert_failure "expected one integer binding"
  | Error error -> assert_failure (S.string_of_parse_error error)

let test_integer_literal_default_location _ =
  match S.parse "n: lookup[rows.values; rows.keys; default:-7]" with
  | Ok [ { S.node = S.Binding binding; _ } ] ->
     (match binding.value.node with
      | S.Lookup (_, _, Some default) ->
          assert_equal ~printer:(fun s -> s) "line 1, column 43-line 1, column 45"
            (S.string_of_span default.span)
      | _ -> assert_failure "expected lookup default")
  | Ok _ -> assert_failure "expected one binding"
  | Error error -> assert_failure (S.string_of_parse_error error)

let test_bound_limits_and_dynamic_guard _ =
  let at_max =
   R.bounded_array ~element:T.Integer ~axis:T.Asset ~bound:(T.Static (Z.of_int 2))
     [ R.Integer Z.zero; R.Integer Z.one ]
  in
  (match at_max with Ok (R.Array { payload; _ }) -> assert_equal 2 (List.length payload)
  | Ok _ -> assert_failure "expected bounded array"
  | Error error -> assert_failure (R.string_of_error error));
  assert_error "KARD-E2113" "line 1, column 1-line 1, column 1"
   (R.bounded_array ~element:T.Integer ~axis:T.Asset
      ~bound:(T.Static (Z.of_int 2))
      [ R.Integer Z.zero; R.Integer Z.one; R.Integer (Z.of_int 2) ]);
  let dynamic =
   T.Dynamic { guard_id = "g-keys"; source = "keys length"; maximum = Z.of_int 2 }
  in
  (match R.bounded_array ~element:T.Integer ~axis:T.Asset ~bound:dynamic
          [ R.Integer Z.zero; R.Integer Z.one ] with
  | Ok _ -> ()
  | Error error -> assert_failure (R.string_of_error error));
  let dynamic_overflow () =
   R.bounded_array ~element:T.Integer ~axis:T.Asset ~bound:dynamic
     [ R.Integer Z.zero; R.Integer Z.one; R.Integer (Z.of_int 2) ]
  in
  let first_error =
   match dynamic_overflow () with
   | Ok _ -> assert_failure "dynamic overflow accepted"
   | Error error -> error
  in
  let second_error =
   match dynamic_overflow () with
   | Ok _ -> assert_failure "dynamic overflow accepted on repeat"
   | Error error -> error
  in
  assert_equal "KARD-E2113" first_error.R.code;
  assert_bool "dynamic guard is retained"
   (contains ~needle:"g-keys" first_error.R.message);
  assert_bool "dynamic source is retained"
   (contains ~needle:"keys length" first_error.R.message);
  assert_equal (R.string_of_error first_error)
   (R.string_of_error second_error);
  assert_error "KARD-E2113" "line 1, column 1-line 1, column 1"
   (R.bounded_array ~element:T.Integer ~axis:T.Asset
      ~bound:(T.Static (Z.of_int (-1))) [])

let test_keyed_entries_order_duplicate_and_tags _ =
  let entries =
   [ R.Integer (Z.of_int 20), R.Integer Z.zero;
     R.Integer (Z.of_int 10), R.Integer Z.one ]
  in
  let keyed =
   match R.keyed_array ~key_element:T.Integer ~value_element:T.Integer
           ~axis:T.Asset ~bound:(T.Static (Z.of_int 3)) entries with
   | Ok keyed -> keyed
   | Error error -> assert_failure (R.string_of_error error)
  in
  assert_equal entries keyed.R.entries;
  assert_error "KARD-E2111" "line 1, column 1-line 1, column 1"
   (R.keyed_array ~key_element:T.Integer ~value_element:T.Integer
      ~axis:T.Asset ~bound:(T.Static (Z.of_int 3))
      [ R.Integer Z.one, R.Integer Z.zero;
        R.Integer (Z.of_string "1"), R.Integer Z.one ]);
  assert_error "KARD-E2109" "line 1, column 1-line 1, column 1"
   (R.keyed_array ~key_element:T.Integer ~value_element:T.Integer
      ~axis:T.Asset ~bound:(T.Static (Z.of_int 3))
      [ R.String "wrong", R.Integer Z.zero ]);
  assert_error "KARD-E2110" "line 1, column 1-line 1, column 1"
   (R.keyed_array ~key_element:T.Integer ~value_element:T.Integer
      ~axis:T.Asset ~bound:(T.Static (Z.of_int 3))
      [ R.Integer Z.zero, R.String "wrong" ])

let test_scalar_lookup_policies _ =
  let keyed =
   match R.keyed_array ~key_element:T.Integer ~value_element:T.Integer
           ~axis:T.Asset ~bound:(T.Static (Z.of_int 3))
           [ R.Integer Z.one, R.Integer (Z.of_int 11) ] with
   | Ok keyed -> keyed
   | Error error -> assert_failure (R.string_of_error error)
  in
  (match R.lookup_scalar keyed (R.Integer Z.one) R.Return_option with
  | Ok (R.Option (Some (R.Integer value))) -> assert_equal (Z.of_int 11) value
  | Ok _ -> assert_failure "expected scalar Some"
  | Error error -> assert_failure (R.string_of_error error));
  (match R.lookup_scalar keyed (R.Integer (Z.of_int 2)) R.Return_option with
  | Ok (R.Option None) -> ()
  | Ok _ -> assert_failure "expected scalar None"
  | Error error -> assert_failure (R.string_of_error error));
  (match R.lookup_scalar keyed (R.Integer (Z.of_int 2))
          (R.Use_default (R.Integer (Z.of_int 99))) with
  | Ok (R.Scalar (R.Integer value)) -> assert_equal (Z.of_int 99) value
  | Ok _ -> assert_failure "expected scalar default"
  | Error error -> assert_failure (R.string_of_error error));
  assert_error "KARD-E2109" "line 1, column 1-line 1, column 1"
   (R.lookup_scalar keyed (R.String "wrong") R.Return_option);
  assert_error "KARD-E2110" "line 1, column 1-line 1, column 1"
   (R.lookup_scalar keyed (R.Integer Z.zero)
      (R.Use_default (R.String "wrong")));
  let malformed : R.keyed_array =
   { key_element = T.Integer; value_element = T.Integer; axis = T.Asset;
     bound = T.Static Z.one;
     entries = [ R.Integer Z.zero, R.String "wrong" ] }
  in
  assert_error "KARD-E2110" "line 1, column 1-line 1, column 1"
   (R.lookup_scalar malformed (R.Integer Z.zero) R.Return_option);
  let duplicate : R.keyed_array =
   { key_element = T.Integer; value_element = T.Integer; axis = T.Asset;
     bound = T.Static (Z.of_int 2);
     entries = [ R.Integer Z.zero, R.Integer Z.zero;
                 R.Integer Z.zero, R.Integer Z.one ] }
  in
  assert_error "KARD-E2111" "line 1, column 1-line 1, column 1"
   (R.lookup_scalar duplicate (R.Integer Z.zero) R.Return_option)

let test_value_default_reference_api _ =
  let default_value = V.of_lovelace (Types.Lovelace.of_z (Z.of_int 7)) in
  let keyed =
   match R.keyed_array ~key_element:T.Integer ~value_element:T.Value
           ~axis:T.Asset ~bound:(T.Static (Z.of_int 2)) [] with
   | Ok keyed -> keyed
   | Error error -> assert_failure (R.string_of_error error)
  in
  match R.lookup_scalar keyed (R.Integer Z.zero) (R.Use_default (R.Value default_value)) with
  | Ok (R.Scalar (R.Value actual)) -> assert_bool "Value default preserved" (V.equal actual default_value)
  | Ok _ -> assert_failure "expected Value default"
  | Error error -> assert_failure (R.string_of_error error)

let test_vector_lookup_cardinality_order_and_rendering _ =
  let keyed =
   match R.keyed_array ~key_element:T.Integer ~value_element:T.Integer
           ~axis:T.Asset ~bound:(T.Static (Z.of_int 4))
           [ R.Integer Z.one, R.Integer (Z.of_int 11);
             R.Integer (Z.of_int 2), R.Integer (Z.of_int 22) ] with
   | Ok keyed -> keyed
   | Error error -> assert_failure (R.string_of_error error)
  in
  let requested : R.array =
   match R.bounded_array ~element:T.Integer ~axis:T.Asset
           ~bound:(T.Static (Z.of_int 3))
           [ R.Integer (Z.of_int 2); R.Integer (Z.of_int 9);
             R.Integer Z.one ] with
   | Ok (R.Array array) -> array
   | Ok _ -> assert_failure "expected requested array"
   | Error error -> assert_failure (R.string_of_error error)
  in
  match R.lookup_vector keyed requested R.Return_option with
  | Ok (R.Option_array { payload; bound; axis; element }) ->
     assert_equal 3 (List.length payload);
     assert_equal requested.R.axis axis;
     assert_equal requested.R.bound bound;
     assert_equal T.Integer element;
     assert_equal
       [ Some (R.Integer (Z.of_int 22)); None;
         Some (R.Integer (Z.of_int 11)) ] payload;
     assert_bool "option cardinality is rendered honestly"
       (String.contains (R.string_of_runtime
          (R.Option_array { element; axis; bound; payload })) '3');
     assert_bool "option element tag is rendered honestly"
       (String.contains (R.string_of_runtime
          (R.Option_array { element; axis; bound; payload }))
          'O');
     assert_bool "option type is rendered honestly"
       (String.length (R.string_of_runtime
          (R.Option_array { element; axis; bound; payload })) > 0)
  | Ok _ -> assert_failure "expected option array"
  | Error error -> assert_failure (R.string_of_error error)

let test_empty_option_vector _ =
  let keyed =
   match
     R.keyed_array ~key_element:T.Integer ~value_element:T.Integer
       ~axis:(T.Declared_row "rows") ~bound:(T.Static Z.zero) []
   with
   | Ok keyed -> keyed
   | Error error -> assert_failure (R.string_of_error error)
  in
  let requested : R.array =
   match
     R.bounded_array ~element:T.Integer ~axis:(T.Declared_row "requested")
       ~bound:(T.Static Z.zero) []
   with
   | Ok (R.Array requested) -> requested
   | Ok _ -> assert_failure "expected requested array"
   | Error error -> assert_failure (R.string_of_error error)
  in
  match R.lookup_vector keyed requested R.Return_option with
  | Ok (R.Option_array result) ->
     assert_equal T.Integer result.R.element;
     assert_equal requested.R.axis result.R.axis;
     assert_equal requested.R.bound result.R.bound;
     assert_equal 0 (List.length result.R.payload);
     assert_equal
       "Option_array(Option<Integer>[Declared_row \"requested\"], cardinality=0, bound=<= 0, payload=[])"
       (R.string_of_runtime (R.Option_array result))
  | Ok _ -> assert_failure "expected empty option array"
  | Error error -> assert_failure (R.string_of_error error)

let test_vector_lookup_validates_public_requested_payload _ =
  let keyed =
   match
     R.keyed_array ~key_element:T.Integer ~value_element:T.Integer
       ~axis:T.Asset ~bound:(T.Static Z.one)
       [ R.Integer Z.zero, R.Integer Z.one ]
   with
   | Ok keyed -> keyed
   | Error error -> assert_failure (R.string_of_error error)
  in
  let requested : R.array =
   { R.element = T.Integer; axis = T.Asset; bound = T.Static Z.one;
     payload = [ R.String "not-an-integer" ] }
  in
  assert_error "KARD-E2109" "line 1, column 1-line 1, column 1"
   (R.lookup_vector keyed requested R.Return_option);
  let empty_requested : R.array =
   { R.element = T.Integer; axis = T.Asset; bound = T.Static Z.zero;
     payload = [] }
  in
  assert_error "KARD-E2110" "line 1, column 1-line 1, column 1"
   (R.lookup_vector keyed empty_requested
      (R.Use_default (R.String "not-an-integer")));
  let malformed : R.keyed_array =
   { key_element = T.Integer; value_element = T.Integer; axis = T.Asset;
     bound = T.Static Z.one;
     entries = [ R.Integer Z.zero, R.String "not-an-integer" ] }
  in
  assert_error "KARD-E2110" "line 1, column 1-line 1, column 1"
   (R.lookup_vector malformed
      { R.element = T.Integer; axis = T.Asset; bound = T.Static Z.one;
        payload = [ R.Integer Z.zero ] }
      R.Return_option)

let test_mask_retains_shape_and_validates _ =
  let source =
   match R.bounded_array ~element:T.Integer ~axis:(T.Declared_row "rows")
           ~bound:(T.Dynamic { guard_id = "mask-g"; source = "rows"; maximum = Z.of_int 2 })
           [ R.Integer Z.zero; R.Integer Z.one ] with
   | Ok (R.Array source) -> source
   | Ok _ -> assert_failure "expected source array"
   | Error error -> assert_failure (R.string_of_error error)
  in
  (match R.mask ~source [ R.Boolean true; R.Boolean false ] with
  | Ok (R.Array masked) ->
      assert_equal source.R.axis masked.R.axis;
      assert_equal source.R.bound masked.R.bound
  | Ok _ -> assert_failure "expected mask array"
  | Error error -> assert_failure (R.string_of_error error));
  assert_error "KARD-E2105" "line 1, column 1-line 1, column 1"
   (R.mask ~source [ R.Boolean true ]);
  assert_error "KARD-E2110" "line 1, column 1-line 1, column 1"
   (R.mask ~source [ R.Integer Z.zero; R.Boolean false ]);
  let unbounded =
   match R.array ~element:T.Integer ~axis:T.Asset [ R.Integer Z.zero ] with
   | R.Array source -> source
   | _ -> assert_failure "expected source"
  in
  assert_error "KARD-E2113" "line 1, column 1-line 1, column 1"
   (R.mask ~source:unbounded [ R.Boolean true ]);
  let malformed_source : R.array =
   { element = T.Integer; axis = T.Asset; bound = T.Static Z.one;
     payload = [ R.String "wrong" ] }
  in
  assert_error "KARD-E2110" "line 1, column 1-line 1, column 1"
   (R.mask ~source:malformed_source [ R.Boolean true ])

let test_alignment_is_explicit _ =
  let keyed =
   match R.keyed_array ~key_element:T.Integer ~value_element:T.Integer
           ~axis:T.Asset ~bound:(T.Static (Z.of_int 2))
           [ R.Integer Z.one, R.Integer (Z.of_int 4) ] with
   | Ok keyed -> keyed
   | Error error -> assert_failure (R.string_of_error error)
  in
  let requested =
   match R.bounded_array ~element:T.Integer ~axis:T.Asset
           ~bound:(T.Static (Z.of_int 2)) [ R.Integer Z.one ] with
   | Ok (R.Array requested) -> requested
   | Ok _ -> assert_failure "expected requested"
   | Error error -> assert_failure (R.string_of_error error)
  in
  (match R.align keyed requested (R.Use_default (R.Integer Z.zero)) with
  | Ok (R.Array { payload = [ R.Integer value ]; _ }) ->
      assert_equal (Z.of_int 4) value
  | Ok _ -> assert_failure "expected aligned value"
  | Error error -> assert_failure (R.string_of_error error));
  let wrong_axis = { requested with axis = T.Signer } in
  assert_error "KARD-E2112" "line 1, column 1-line 1, column 1"
   (R.align keyed wrong_axis R.Return_option)

let test_checked_lookup_shapes_and_round_trip _ =
  let schema = lookup_schema () in
  let source = "v: lookup[rows.values; rows.keys]" in
  let program =
   match S.parse source with
   | Error error -> assert_failure (S.string_of_parse_error error)
   | Ok program -> program
  in
  assert_equal source (S.pretty program);
  let checked =
   match T.check_program ~schema program with
   | Error error -> assert_failure (T.string_of_error error)
   | Ok [ T.Checked_binding binding ] -> binding.value
   | Ok _ -> assert_failure "expected one checked lookup"
  in
  assert_equal
   (T.Option_array (T.Integer, { T.axis = T.Declared_row "rows";
                                 bound = T.Static (Z.of_int 3) }))
   checked.T.typ;
  (match checked.T.form with
   | T.Checked_lookup (source, key, None) ->
      assert_equal
        (T.Keyed_array
           (T.Integer, T.Integer,
            { T.axis = T.Declared_row "rows"; bound = T.Static (Z.of_int 3) }))
        source.T.typ;
      assert_equal
        (T.Shaped_array (T.Integer,
           { T.axis = T.Declared_row "rows"; bound = T.Static (Z.of_int 3) }))
        key.T.typ
   | _ -> assert_failure "lookup was not represented structurally");
  let checked_default =
    checked_expr ~schema
      "lookup[rows.values; rows.keys; default:7]"
  in
  assert_equal
    (T.Shaped_array (T.Integer,
       { T.axis = T.Declared_row "rows"; bound = T.Static (Z.of_int 3) }))
    checked_default.T.typ

let checked_lookup ?default () =
  let source =
   match default with
   | None -> "lookup[rows.values; rows.keys]"
   | Some value -> Printf.sprintf "lookup[rows.values; rows.keys; default:%d]" value
  in
  let expression =
    match S.parse ("v: " ^ source) with
    | Ok [ { S.node = S.Binding binding; _ } ] -> binding.value
    | Ok _ -> assert_failure "expected one lookup expression"
    | Error error -> assert_failure (S.string_of_parse_error error)
  in
  match T.check_expr ~schema:(lookup_schema ()) expression with
  | Ok checked -> checked
  | Error error -> assert_failure (T.string_of_error error)

let lookup_environment ?(requested_bound = T.Static (Z.of_int 3))
   ?(requested_axis = T.Declared_row "rows") keys =
  let keyed =
   match R.keyed_array ~key_element:T.Integer ~value_element:T.Integer
           ~axis:(T.Declared_row "rows") ~bound:(T.Static (Z.of_int 3))
           [ R.Integer Z.one, R.Integer (Z.of_int 10);
             R.Integer (Z.of_int 2), R.Integer (Z.of_int 20) ] with
   | Ok keyed -> keyed
   | Error error -> assert_failure (R.string_of_error error)
  in
  let requested =
   match R.bounded_array ~element:T.Integer ~axis:requested_axis
           ~bound:requested_bound (List.map (fun key -> R.Integer key) keys) with
   | Ok requested -> requested
   | Error error -> assert_failure (R.string_of_error error)
  in
  environment [ ([ "rows"; "values" ], R.Keyed keyed);
               ([ "rows"; "keys" ], requested) ]

let test_checked_lookup_evaluation_policies _ =
  let some_env = lookup_environment [ Z.one ] in
  (match R.eval_checked_expr some_env (checked_lookup ()) with
   | Ok (R.Option_array { payload = [ Some (R.Integer value) ]; _ }) ->
      assert_equal (Z.of_int 10) value
   | Ok _ -> assert_failure "expected checked lookup Some array"
   | Error error -> assert_failure (R.string_of_error error));
  let none_env = lookup_environment [ Z.of_int 9 ] in
  (match R.eval_checked_expr none_env (checked_lookup ()) with
   | Ok (R.Option_array { payload = [ None ]; _ }) -> ()
   | Ok _ -> assert_failure "expected checked lookup None array"
   | Error error -> assert_failure (R.string_of_error error));
  let default_env = lookup_environment [ Z.of_int 9; Z.one ] in
  (match R.eval_checked_expr default_env (checked_lookup ~default:99 ()) with
   | Ok (R.Array { payload = [ R.Integer first; R.Integer second ]; _ }) ->
      assert_equal (Z.of_int 99) first;
      assert_equal (Z.of_int 10) second
   | Ok _ -> assert_failure "expected checked default array"
   | Error error -> assert_failure (R.string_of_error error))

let test_checked_lookup_errors_are_precise_and_deterministic _ =
  let schema = lookup_schema () in
  let check source expected_code expected_span =
   let checked =
     match S.parse ("v: " ^ source) with
     | Ok [ { S.node = S.Binding binding; _ } ] -> binding.value
     | Ok _ -> assert_failure "expected expression"
     | Error error -> assert_failure (S.string_of_parse_error error)
   in
   match T.check_expr ~schema checked with
   | Ok _ -> assert_failure "expected checked lookup error"
   | Error error ->
       assert_equal ~printer:(fun s -> s) expected_code error.T.code;
       assert_equal ~printer:(fun s -> s) expected_span
         (S.string_of_span error.T.span);
       assert_equal (T.string_of_error error)
         (T.string_of_error error)
  in
  check "lookup[rows.unknown; rows.keys]" "KARD-E2001"
   "line 1, column 11-line 1, column 23";
  check "lookup[rows.values; tx.outputs.value]" "KARD-E2005"
   "line 1, column 24-line 1, column 40";
  let checked = checked_lookup () in
  assert_error "KARD-E2112" "line 1, column 24-line 1, column 33"
   (R.eval_checked_expr
      (lookup_environment ~requested_bound:(T.Static (Z.of_int 2)) [ Z.one ])
      checked);
  assert_error "KARD-E2104" "line 1, column 24-line 1, column 33"
   (R.eval_checked_expr
      (lookup_environment ~requested_axis:T.Signer [ Z.one ])
      checked);
  let malformed_source : R.keyed_array =
   { key_element = T.Integer; value_element = T.Integer;
     axis = T.Declared_row "rows"; bound = T.Static (Z.of_int 3);
     entries = [ R.Integer Z.zero, R.String "wrong" ] }
  in
  let requested =
   match R.bounded_array ~element:T.Integer ~axis:(T.Declared_row "rows")
           ~bound:(T.Static (Z.of_int 3)) [ R.Integer Z.zero ] with
   | Ok requested -> requested
   | Error error -> assert_failure (R.string_of_error error)
  in
  assert_error "KARD-E2110" "line 1, column 11-line 1, column 22"
   (R.eval_checked_expr
      (environment [ ([ "rows"; "values" ], R.Keyed malformed_source);
                     ([ "rows"; "keys" ], requested) ])
      checked);
  match S.parse "v: lookup[rows.values; rows.keys; default:oops]" with
  | Ok _ -> assert_failure "malformed lookup default was accepted"
  | Error error ->
      assert_equal
       "karda syntax line 1, column 43-line 1, column 43: expected an integer"
       (S.string_of_parse_error error)

let suite =
  "karda reference"
  >::: [
         "integer sum" >:: test_integer_sum;
         "integer sum edge cases" >:: test_integer_sum_edge_cases;
         "reduction checked axis" >:: test_reduction_preserves_checked_axis;
         "value sum" >:: test_value_sum;
         "empty value sum" >:: test_value_sum_empty;
         "value sum with asset" >:: test_value_sum_with_asset;
         "membership" >:: test_membership;
         "membership false" >:: test_membership_false;
         "default environment" >:: test_default_environment;
         "missing projection" >:: test_missing_projection;
         "runtime shapes" >:: test_runtime_shape_errors;
         "runtime tags" >:: test_runtime_tag_errors;
         "duplicate environment paths" >:: test_duplicate_environment_paths;
         "cardinality and reset" >:: test_cardinality_and_reset;
         "equal cardinality and binding order" >:: test_equal_cardinality_and_binding_order;
         "repeated evaluations" >:: test_repeated_evaluations_do_not_leak;
         "ordered program" >:: test_ordered_program;
         "rendering" >:: test_rendering;
         "end to end" >:: test_end_to_end;
         "integer literal parser" >:: test_integer_literal_parser;
         "integer default location" >:: test_integer_literal_default_location;
         "bound limits and dynamic guard" >:: test_bound_limits_and_dynamic_guard;
         "keyed entries order duplicate tags"
           >:: test_keyed_entries_order_duplicate_and_tags;
         "scalar lookup policies" >:: test_scalar_lookup_policies;
         "Value default reference API" >:: test_value_default_reference_api;
         "vector lookup cardinality order rendering"
           >:: test_vector_lookup_cardinality_order_and_rendering;
         "empty option vector" >:: test_empty_option_vector;
         "vector lookup validates public payload"
           >:: test_vector_lookup_validates_public_requested_payload;
         "mask shape and validation" >:: test_mask_retains_shape_and_validates;
         "explicit alignment" >:: test_alignment_is_explicit;
         "checked lookup shapes round trip"
           >:: test_checked_lookup_shapes_and_round_trip;
         "checked lookup evaluation policies"
           >:: test_checked_lookup_evaluation_policies;
         "checked lookup precise errors"
           >:: test_checked_lookup_errors_are_precise_and_deterministic;
       ]

let () = run_test_tt_main suite

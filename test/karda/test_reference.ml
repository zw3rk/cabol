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
  | Ok [ binding ] ->
      (match T.check_expr ~schema binding.node.value with
       | Ok checked -> checked
       | Error error -> assert_failure (T.string_of_error error))
  | Ok _ -> assert_failure "expected one expression"

let custom_schema path element axis =
  match T.add_projection T.default_schema ~path ~element ~axis with
  | Ok schema -> schema
  | Error error -> assert_failure (T.string_of_schema_error error)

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
       ]

let () = run_test_tt_main suite

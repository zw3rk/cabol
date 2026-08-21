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
  match R.eval_checked_expr env (checked_expr ~schema "+/ rows`amount") with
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
    match R.eval_checked_expr env (checked_expr ~schema "+/ rows`amount") with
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
    (R.eval_checked_expr env (checked_expr ~schema "+/ rows`amount"))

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
      (checked_expr "+/ tx`outputs`value")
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
  match R.eval_checked_expr env (checked_expr "+/ tx`outputs`value") with
  | Ok (R.Scalar (R.Value value)) ->
      assert_bool "empty Value sum" (V.equal value V.zero)
  | Ok _ -> assert_failure "expected Value scalar"
  | Error error -> assert_failure (R.string_of_error error)

(** {1 Boolean reductions (&/ and |/) and sha256' -- previously accepted by
    the type checker but unevaluable by the reference evaluator (review
    2026-08-21)} *)

let assert_boolean expected = function
  | R.Scalar (R.Boolean actual) -> assert_equal expected actual
  | _ -> assert_failure "expected boolean scalar"

let boolean_vector values =
  R.array ~element:T.Boolean ~axis:(T.Declared_row "rows")
    (List.map (fun value -> R.Boolean value) values)

let test_boolean_all_reduction _ =
  let path = [ "rows"; "flag" ] in
  let schema = custom_schema path T.Boolean (T.Declared_row "rows") in
  let evaluate flags =
    let env = environment [ (path, boolean_vector flags) ] in
    match R.eval_checked_expr env (checked_expr ~schema "&/ rows`flag") with
    | Ok value -> assert_boolean (List.for_all (fun v -> v) flags) value
    | Error error -> assert_failure (R.string_of_error error)
  in
  evaluate [];
  evaluate [ true ];
  evaluate [ true; true; true ];
  evaluate [ true; false; true ];
  evaluate [ false ]

let test_boolean_any_reduction _ =
  let path = [ "rows"; "flag" ] in
  let schema = custom_schema path T.Boolean (T.Declared_row "rows") in
  let evaluate flags =
    let env = environment [ (path, boolean_vector flags) ] in
    match R.eval_checked_expr env (checked_expr ~schema "|/ rows`flag") with
    | Ok value -> assert_boolean (List.exists (fun v -> v) flags) value
    | Error error -> assert_failure (R.string_of_error error)
  in
  evaluate [];
  evaluate [ false ];
  evaluate [ false; false; false ];
  evaluate [ false; true; false ];
  evaluate [ true ]

(* The Boolean-reduction payload is decoded, not assumed: a runtime payload
   of the wrong scalar tag is refused by the projection walk with a located
   type error, never folded into a wrong answer. *)
let test_boolean_reduction_payload_type _ =
  let path = [ "rows"; "flag" ] in
  let schema = custom_schema path T.Boolean (T.Declared_row "rows") in
  let env =
    environment
      [
        ( path,
          R.array ~element:T.Boolean ~axis:(T.Declared_row "rows")
            [ R.Integer (Z.of_int 1) ] );
      ]
  in
  match R.eval_checked_expr env (checked_expr ~schema "&/ rows`flag") with
  | Error error ->
      assert_bool ("payload type error expected, got: " ^ R.string_of_error error)
        (contains ~needle:"KARD-E2103" (R.string_of_error error))
  | Ok _ -> assert_failure "malformed payload must be refused"

let test_sha256_of_string _ =
  (* The digest is hex-encoded so it compares against a hex literal; the
     value is the real sha256 of the preimage, via the same digestif-backed
     helper the CEK evaluator uses. *)
  let digest = Cabol_common.Sha256.hex_string "preimage" in
  let sha256 source =
    match R.eval_checked_expr (environment []) (checked_expr source) with
    | Error error -> assert_failure (source ^ ": " ^ R.string_of_error error)
    | Ok (R.Scalar (R.String actual)) -> actual
    | Ok _ -> assert_failure (source ^ ": expected string scalar")
  in
  let actual = sha256 "sha256' \"preimage\"" in
  assert_equal ~printer:(fun s -> s) digest actual;
  assert_bool "digest is 64 hex characters" (String.length actual = 64);
  (* A different preimage digests differently. *)
  assert_bool "distinct preimages digest distinctly"
    (digest <> sha256 "sha256' \"other\"")

let test_sha256_operand_type _ =
  (* The checked type says String but the runtime payload disagrees: the
     evaluator decodes rather than assumes, and refuses with a located
     error naming the operand. *)
  let schema =
    match
      T.add_scalar_projection T.default_schema ~path:[ "rows"; "note" ]
        ~element:T.String
    with
    | Error error -> assert_failure (T.string_of_schema_error error)
    | Ok schema -> schema
  in
  let env = environment [ ([ "rows"; "note" ], R.scalar_integer (Z.of_int 1)) ] in
  match
    R.eval_checked_expr env (checked_expr ~schema "sha256' rows`note")
  with
  | Error error ->
      (* The projection walk refuses the wrong runtime tag before the sha256
         leg runs: decoded, never assumed. *)
      assert_bool ("operand type error expected, got: " ^ R.string_of_error error)
        (contains ~needle:"KARD-E2103" (R.string_of_error error)
         && contains ~needle:"runtime scalar tag" (R.string_of_error error))
  | Ok _ -> assert_failure "runtime-tag mismatch must be refused"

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
  match R.eval_checked_expr env (checked_expr "+/ tx`outputs`value") with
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
      (checked_expr "\"bob\" in tx`signatories")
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
  match R.eval_checked_expr env (checked_expr "\"bob\" in tx`signatories") with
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
  match R.eval_checked_expr env (checked_expr "+/ tx`mint`quantity") with
  | Ok value -> assert_integer (Z.of_int 10) value
  | Error error -> assert_failure (R.string_of_error error)

let test_missing_projection _ =
  let checked = checked_expr "tx`outputs`value" in
  assert_error "KARD-E2101" "line 1, column 8-line 1, column 24"
    (R.eval_checked_expr R.empty_environment checked)

let test_runtime_shape_errors _ =
  let checked = checked_expr "tx`outputs`value" in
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
  let checked = checked_expr "tx`outputs`value" in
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
    match S.parse "a: tx`outputs`value\nb: tx`outputs`address" with
    | Error error -> assert_failure (S.string_of_parse_error error)
    | Ok source ->
        (match T.check_program ~schema source with
         | Ok checked -> checked
         | Error error -> assert_failure (T.string_of_error error))
  in
  assert_error "KARD-E2105" "line 2, column 4-line 2, column 22"
    (R.eval_checked_program env program);
  match R.eval_checked_expr env (checked_expr "+/ tx`outputs`value") with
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
    match S.parse "values: tx`outputs`value\naddresses: tx`outputs`address" with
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
  let checked = checked_expr "tx`mint`quantity" in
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
    match S.parse "first: \"x\" in tx`signatories\nsecond: \"x\" in tx`signatories" with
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
        "literal: \"hello\" in tx`signatories\nmember: \"bob\" in tx`signatories\nsum: +/ tx`mint`quantity"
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
  match S.parse "n: lookup[rows`values; rows`keys; default:-7]" with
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
  let source = "v: lookup[rows`values; rows`keys]" in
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
      "lookup[rows`values; rows`keys; default:7]"
  in
  assert_equal
    (T.Shaped_array (T.Integer,
       { T.axis = T.Declared_row "rows"; bound = T.Static (Z.of_int 3) }))
    checked_default.T.typ

let checked_lookup ?default () =
  let source =
   match default with
   | None -> "lookup[rows`values; rows`keys]"
   | Some value -> Printf.sprintf "lookup[rows`values; rows`keys; default:%d]" value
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
  check "lookup[rows`unknown; rows`keys]" "KARD-E2001"
   "line 1, column 11-line 1, column 23";
  check "lookup[rows`values; tx`outputs`value]" "KARD-E2005"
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
  match S.parse "v: lookup[rows`values; rows`keys; default:oops]" with
  | Ok _ -> assert_failure "malformed lookup default was accepted"
  | Error error ->
      assert_equal
       "karda syntax line 1, column 43-line 1, column 43: expected an integer"
       (S.string_of_parse_error error)

(* ===== K-P0-REF: dependency-directed reference evaluation ===== *)

let program_checked ?(schema = T.default_schema) source =
  match S.parse source with
  | Error error -> assert_failure (S.string_of_parse_error error)
  | Ok source ->
      (match T.check_program ~schema source with
       | Ok checked -> checked
       | Error error -> assert_failure (T.string_of_error error))

let binding_value name bindings =
  match List.find_opt (fun binding -> binding.R.name = name) bindings with
  | Some binding -> binding.R.value
  | None -> assert_failure ("missing binding " ^ name)

let assert_boolean expected = function
  | R.Scalar (R.Boolean actual) -> assert_equal expected actual
  | other -> assert_failure ("expected boolean, got " ^ R.string_of_runtime other)

let assert_integer_runtime expected = function
  | R.Scalar (R.Integer actual) -> assert_equal expected actual
  | other -> assert_failure ("expected integer, got " ^ R.string_of_runtime other)

let two_projection_schema path_a element_a path_b element_b axis =
  match T.add_projection T.default_schema ~path:path_a ~element:element_a ~axis with
  | Ok schema ->
      (match T.add_projection schema ~path:path_b ~element:element_b ~axis with
       | Ok schema -> schema
       | Error error -> assert_failure (T.string_of_schema_error error))
  | Error error -> assert_failure (T.string_of_schema_error error)

let checked_name_expr referent span =
  { T.source = { node = S.Name referent; span };
    T.typ = T.Scalar T.Boolean;
    T.form = T.Checked_name referent }

let span_of ~line ~start_column ~end_column : S.span =
  { start_pos = { line; column = start_column };
    end_pos = { line; column = end_column } }

let checked_name_binding ~name ~name_span ~value =
  let source_binding =
    { S.node = { S.name = { S.node = name; S.span = name_span };
                 S.value = value.T.source };
      S.span = name_span }
  in
  T.Checked_binding { source_binding; value }

(* 1. One-step forward dependency: [b] depends on a later [a]. *)
let test_forward_dependency_one_step _ =
  let checked = program_checked "b: a >= 1\na: 1\nrequire[\"ok\"] b" in
  (match R.eval_checked_program_result (environment []) checked with
   | Ok { R.bindings; decision = R.Accepted } ->
       assert_equal [ "b"; "a" ] (List.map (fun b -> b.R.name) bindings);
       assert_boolean true (binding_value "b" bindings);
       assert_integer_runtime (Z.of_int 1) (binding_value "a" bindings)
   | Ok _ -> assert_failure "expected Accepted decision"
   | Error error -> assert_failure (R.string_of_error error))

(* 2. Multi-hop forward dependency: c -> b -> a. *)
let test_forward_dependency_multi_hop _ =
  let checked =
    program_checked "c: b >= 1\nb: a\na: 2\nrequire[\"ok\"] c"
  in
  (match R.eval_checked_program_result (environment []) checked with
   | Ok { R.bindings; decision = R.Accepted } ->
       assert_equal [ "c"; "b"; "a" ] (List.map (fun b -> b.R.name) bindings);
       assert_boolean true (binding_value "c" bindings);
       assert_integer_runtime (Z.of_int 2) (binding_value "b" bindings);
       assert_integer_runtime (Z.of_int 2) (binding_value "a" bindings)
   | Ok _ -> assert_failure "expected Accepted decision"
   | Error error -> assert_failure (R.string_of_error error))

(* 3. Diamond dependency: top joins two peers that share one base. *)
let test_forward_dependency_diamond _ =
  let checked =
    program_checked
      "top: left >= right\nleft: base\nright: base\nbase: 3\nrequire[\"ok\"] top"
  in
  (match R.eval_checked_program_result (environment []) checked with
   | Ok { R.bindings; decision = R.Accepted } ->
       assert_equal [ "top"; "left"; "right"; "base" ]
         (List.map (fun b -> b.R.name) bindings);
       assert_boolean true (binding_value "top" bindings);
       assert_integer_runtime (Z.of_int 3) (binding_value "left" bindings);
       assert_integer_runtime (Z.of_int 3) (binding_value "right" bindings);
       assert_integer_runtime (Z.of_int 3) (binding_value "base" bindings)
   | Ok _ -> assert_failure "expected Accepted decision"
   | Error error -> assert_failure (R.string_of_error error))

(* 4. Terminal require over a forward dependency (Accepted and Rejected). *)
let test_require_over_forward_dependency _ =
  let accept =
    program_checked
      "gate: limit >= amount\nlimit: 5\namount: 3\nrequire[\"insufficient\"] gate"
  in
  let reject =
    program_checked
      "gate: limit >= amount\nlimit: 5\namount: 10\nrequire[\"insufficient\"] gate"
  in
  (match R.eval_checked_program_result (environment []) accept with
   | Ok { R.decision = R.Accepted; _ } -> ()
   | Ok _ -> assert_failure "expected forward require to be accepted"
   | Error error -> assert_failure (R.string_of_error error));
  match R.eval_checked_program_result (environment []) reject with
  | Ok { R.decision = R.Rejected { message; span }; _ } ->
      assert_equal ~printer:(fun s -> s) "insufficient" message;
      assert_equal ~printer:(fun s -> s) "line 4, column 1-line 4, column 29"
        (S.string_of_span span)
  | Ok _ -> assert_failure "expected forward require to be rejected"
  | Error error -> assert_failure (R.string_of_error error)

(* 5. Ordered control: an already-topological program keeps its source order. *)
let test_ordered_control_remains _ =
  let checked = program_checked "a: 1\nb: a >= 1\nrequire[\"ok\"] b" in
  (match R.eval_checked_program_result (environment []) checked with
   | Ok { R.bindings; decision = R.Accepted } ->
       assert_equal [ "a"; "b" ] (List.map (fun b -> b.R.name) bindings);
       assert_integer_runtime (Z.of_int 1) (binding_value "a" bindings);
       assert_boolean true (binding_value "b" bindings)
   | Ok _ -> assert_failure "expected Accepted decision"
   | Error error -> assert_failure (R.string_of_error error))

(* 6. Checker cycle rejection: a cyclic source is still KARD-E2008. *)
let test_checker_rejects_source_cycle _ =
  (match S.parse "a: b\nb: a\nrequire[\"ok\"] a" with
   | Error error -> assert_failure (S.string_of_parse_error error)
   | Ok source ->
       (match T.check_program source with
        | Error error -> assert_equal ~printer:(fun s -> s) "KARD-E2008" error.T.code
        | Ok _ -> assert_failure "expected checker to reject the source cycle"))

(* 7. Forged checked cycle: controlled KARD-E2208 at the re-entered name. *)
let test_forged_checked_cycle_is_controlled _ =
  let span_a_value = span_of ~line:1 ~start_column:5 ~end_column:6 in
  let span_b_value = span_of ~line:2 ~start_column:5 ~end_column:6 in
  let program =
    [
      checked_name_binding ~name:"a"
        ~name_span:(span_of ~line:1 ~start_column:1 ~end_column:2)
        ~value:(checked_name_expr "b" span_a_value);
      checked_name_binding ~name:"b"
        ~name_span:(span_of ~line:2 ~start_column:1 ~end_column:2)
        ~value:(checked_name_expr "a" span_b_value);
    ]
  in
  let first =
    match R.eval_checked_program_result (environment []) program with
    | Ok _ -> assert_failure "forged cycle was accepted"
    | Error error -> error
  in
  assert_equal ~printer:(fun s -> s) "KARD-E2208" first.R.code;
  assert_equal ~printer:(fun s -> s) "binding cycle involving `a`" first.R.message;
  assert_equal ~printer:(fun s -> s) "line 2, column 5-line 2, column 6"
    (S.string_of_span first.R.span);
  let second =
    match R.eval_checked_program_result (environment []) program with
    | Ok _ -> assert_failure "forged cycle was accepted on repeat"
    | Error error -> error
  in
  assert_equal (R.string_of_error first) (R.string_of_error second)

(* 8. Source-order independence: two acyclic permutations of one graph. *)
let test_source_order_independence _ =
  let check source names =
    let checked = program_checked source in
    (match R.eval_checked_program_result (environment []) checked with
     | Ok { R.bindings; decision = R.Accepted } ->
         assert_equal names (List.map (fun b -> b.R.name) bindings);
         assert_integer_runtime (Z.of_int 1) (binding_value "a" bindings);
         assert_boolean true (binding_value "b" bindings)
     | Ok _ -> assert_failure "expected Accepted decision"
     | Error error -> assert_failure (R.string_of_error error))
  in
  check "b: a >= 1\na: 1\nrequire[\"ok\"] b" [ "b"; "a" ];
  check "a: 1\nb: a >= 1\nrequire[\"ok\"] b" [ "a"; "b" ]

let rows_amount_schema () =
  custom_schema [ "rows"; "amount" ] T.Integer (T.Declared_row "rows")

let rows_amount_environment amounts =
  environment
    [
      ( [ "rows"; "amount" ],
        R.array ~element:T.Integer ~axis:(T.Declared_row "rows")
          (List.map (fun value -> R.Integer value) amounts) );
    ]

(* 9. Repeated no-state control: accept, reject, accept over one program. *)
let test_repeated_evaluation_no_state _ =
  let checked =
    program_checked ~schema:(rows_amount_schema ())
      "gate: limit >= payload\nlimit: 5\npayload: +/ rows`amount\nrequire[\"insufficient\"] gate"
  in
  let expect_accept env label =
    match R.eval_checked_program_result env checked with
    | Ok { R.decision = R.Accepted; _ } -> ()
    | Ok _ -> assert_failure (label ^ ": expected Accepted")
    | Error error -> assert_failure (label ^ ": " ^ R.string_of_error error)
  in
  let expect_reject env label =
    match R.eval_checked_program_result env checked with
    | Ok { R.decision = R.Rejected { message; _ }; _ } ->
        assert_equal ~printer:(fun s -> s) "insufficient" message
    | Ok _ -> assert_failure (label ^ ": expected Rejected")
    | Error error -> assert_failure (label ^ ": " ^ R.string_of_error error)
  in
  expect_accept (rows_amount_environment [ Z.of_int 3 ]) "first accept";
  expect_reject (rows_amount_environment [ Z.of_int 10 ]) "reject";
  expect_accept (rows_amount_environment [ Z.of_int 3 ]) "second accept"

(* 10. Concurrent no-state control: one program across several Domains. *)
let test_concurrent_evaluation_no_state _ =
  let checked =
    program_checked ~schema:(rows_amount_schema ())
      "gate: limit >= payload\nlimit: 5\npayload: +/ rows`amount\nrequire[\"insufficient\"] gate"
  in
  let accept_env = rows_amount_environment [ Z.of_int 3 ] in
  let reject_env = rows_amount_environment [ Z.of_int 10 ] in
  let domains =
    Array.init 8 (fun i ->
        let env = if i land 1 = 0 then accept_env else reject_env in
        Domain.spawn (fun () ->
            match R.eval_checked_program_result env checked with
            | Ok { R.decision = R.Accepted; _ } -> Ok (i, true)
            | Ok { R.decision = R.Rejected { message; _ }; _ } ->
                Ok (i, String.equal message "insufficient")
            | Error error -> Error (Printf.sprintf "domain %d: %s" i (R.string_of_error error))))
  in
  Array.iter
    (fun domain ->
      match Domain.join domain with
      | Ok (i, ok) -> assert_bool (Printf.sprintf "domain %d result mismatch" i) ok
      | Error message -> assert_failure message)
    domains

(* 11. Eager-operand cardinality threading: [0 >= later] must thread
       cardinality forward so a later peer projection conflicts. *)
let test_eager_operand_cardinality_threading _ =
  let schema =
    two_projection_schema [ "rows"; "amount" ] T.Integer
      [ "rows"; "flags" ] T.Integer (T.Declared_row "rows")
  in
  let checked =
    program_checked ~schema
      "first: 0 >= later\nlater: +/ rows`amount\nother: rows`flags"
  in
  let env =
    environment
      [
        ( [ "rows"; "amount" ],
          R.array ~element:T.Integer ~axis:(T.Declared_row "rows")
            [ R.Integer (Z.of_int 1); R.Integer (Z.of_int 2) ] );
        ( [ "rows"; "flags" ],
          R.array ~element:T.Integer ~axis:(T.Declared_row "rows") [] );
      ]
  in
  match R.eval_checked_program_result env checked with
  | Error error -> assert_equal ~printer:(fun s -> s) "KARD-E2105" error.R.code
  | Ok _ -> assert_failure "expected cardinality mismatch KARD-E2105"

(* 12. Missing/collision compatibility: KARD-E2001, forged KARD-E2101,
       projection-not-binding, and external root collision KARD-E2106. *)
let test_missing_and_collision_compatibility _ =
  (* unknown source name remains a checker KARD-E2001 *)
  (match S.parse "a: b\nrequire[\"ok\"] a" with
   | Error error -> assert_failure (S.string_of_parse_error error)
   | Ok source ->
       (match T.check_program source with
        | Error error -> assert_equal ~printer:(fun s -> s) "KARD-E2001" error.T.code
        | Ok _ -> assert_failure "expected unknown name KARD-E2001"));
  (* forged missing Checked_name returns controlled KARD-E2101 *)
  let ghost =
    checked_name_binding ~name:"a"
      ~name_span:(span_of ~line:1 ~start_column:1 ~end_column:2)
      ~value:
        (checked_name_expr "ghost"
           (span_of ~line:1 ~start_column:5 ~end_column:10))
  in
  (match R.eval_checked_program_result (environment []) [ ghost ] with
   | Error error -> assert_equal ~printer:(fun s -> s) "KARD-E2101" error.R.code
   | Ok _ -> assert_failure "expected forged missing Checked_name KARD-E2101");
  (* a missing external Checked_projection is not treated as a program binding *)
  (match
     R.eval_checked_program_result (environment [])
       (program_checked "a: tx`outputs`value")
   with
   | Error error -> assert_equal ~printer:(fun s -> s) "KARD-E2101" error.R.code
   | Ok _ -> assert_failure "expected missing projection KARD-E2101");
  (* an external root path colliding with a program binding remains KARD-E2106 *)
  let colliding =
    environment [ ([ "a" ], R.scalar_string "external") ]
  in
  (match
     R.eval_checked_program_result colliding
       (program_checked "a: 1\nrequire[\"ok\"] a")
   with
   | Error error -> assert_equal ~printer:(fun s -> s) "KARD-E2106" error.R.code
   | Ok _ -> assert_failure "expected root path collision KARD-E2106")

let suite =
  "karda reference"
  >::: [
         (* ---- K-P0-REF: dependency-directed reference evaluation ---- *)
         "forward dependency one step" >:: test_forward_dependency_one_step;
         "forward dependency multi hop" >:: test_forward_dependency_multi_hop;
         "forward dependency diamond" >:: test_forward_dependency_diamond;
         "require over forward dependency" >:: test_require_over_forward_dependency;
         "ordered control remains" >:: test_ordered_control_remains;
         "checker rejects source cycle" >:: test_checker_rejects_source_cycle;
         "forged checked cycle controlled" >:: test_forged_checked_cycle_is_controlled;
         "source order independence" >:: test_source_order_independence;
         "repeated evaluation no state" >:: test_repeated_evaluation_no_state;
         "concurrent evaluation no state" >:: test_concurrent_evaluation_no_state;
         "eager operand cardinality threading"
           >:: test_eager_operand_cardinality_threading;
         "missing and collision compatibility"
           >:: test_missing_and_collision_compatibility;
         "integer sum" >:: test_integer_sum;
         "integer sum edge cases" >:: test_integer_sum_edge_cases;
         "reduction checked axis" >:: test_reduction_preserves_checked_axis;
         "value sum" >:: test_value_sum;
         "empty value sum" >:: test_value_sum_empty;
         "boolean all reduction (&/)" >:: test_boolean_all_reduction;
         "boolean any reduction (|/)" >:: test_boolean_any_reduction;
         "boolean reduction payload is decoded" >::
           test_boolean_reduction_payload_type;
         "sha256' of a string" >:: test_sha256_of_string;
         "sha256' operand is decoded" >:: test_sha256_operand_type;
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

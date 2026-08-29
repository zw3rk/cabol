(* Pre-lane installed API: [v2_const_decl] exposes [elements : expr list].
   External construct + pattern-match through [cabol.pascard]. Replaces the
   lane-local [Set_members] compat probe that did not test the real base API. *)

open OUnit2

module S = Cabol_pascard.Surface_ast

let pos ~line ~column = { S.offset = 0; line; column }

let dummy_span =
  {
    S.filename = "compat/v2_const_elements.pascard";
    start_pos = pos ~line:1 ~column:1;
    end_pos = pos ~line:1 ~column:4;
  }

let test_v2_const_decl_elements_construct_and_pattern_match _ =
  let member =
    S.Identifier { S.spelling = "ben"; span = dummy_span }
  in
  let name = { S.spelling = "authorized"; span = dummy_span } in
  let typ =
    S.Named { S.spelling = "Authorized"; span = dummy_span }
  in
  let decl : S.v2_const_decl =
    { name; typ; elements = [ member ]; span = dummy_span }
  in
  match decl with
  | { S.elements = [ S.Identifier id ]; _ } ->
      assert_equal ~msg:"elements member spelling" "ben" id.S.spelling;
      assert_equal ~msg:"const name" "authorized" decl.S.name.S.spelling
  | { S.elements; _ } ->
      assert_failure
        (Printf.sprintf "expected singleton Identifier elements, got %d"
           (List.length elements))

let test_scalar_elements_singleton_shape _ =
  let lit =
    S.String_literal
      {
        S.value =
          "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
        span = dummy_span;
      }
  in
  let decl : S.v2_const_decl =
    {
      name = { S.spelling = "ben"; span = dummy_span };
      typ = S.Scalar S.PaymentKeyHash;
      elements = [ lit ];
      span = dummy_span;
    }
  in
  assert_equal ~msg:"scalar uses singleton elements" 1
    (List.length decl.S.elements)

let suite =
  "pascard-v2-const-elements-api"
  >::: [
         "v2_const_decl.elements construct/pattern-match"
         >:: test_v2_const_decl_elements_construct_and_pattern_match;
         "scalar PaymentKeyHash singleton elements shape"
         >:: test_scalar_elements_singleton_shape;
       ]

let () = run_test_tt_main suite

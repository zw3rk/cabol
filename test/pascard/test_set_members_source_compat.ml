(* Installed-client / source-compat for public additive [v2_const_init].
   Constructs and pattern-matches [Set_members of expr list] exactly — the
   type remains public even though [v2_const_decl] uses [elements]. *)

open OUnit2

module S = Cabol_pascard.Surface_ast

let pos ~line ~column = { S.offset = 0; line; column }

let dummy_span =
  {
    S.filename = "compat/set_members.pascard";
    start_pos = pos ~line:1 ~column:1;
    end_pos = pos ~line:1 ~column:4;
  }

let test_set_members_construct_and_pattern_match _ =
  let member =
    S.Identifier { S.spelling = "ben"; span = dummy_span }
  in
  let init = S.Set_members [ member ] in
  match init with
  | S.Set_members elements ->
      assert_equal ~msg:"Set_members carries expr list" 1 (List.length elements);
      (match List.hd elements with
       | S.Identifier id ->
           assert_equal ~msg:"member spelling" "ben" id.S.spelling
       | _ -> assert_failure "expected Identifier member")
  | S.Scalar_value _ ->
      assert_failure "Set_members must remain distinguishable from Scalar_value"

let suite =
  "pascard-set-members-source-compat"
  >::: [
         "Set_members of expr list construct/pattern-match"
         >:: test_set_members_construct_and_pattern_match;
       ]

let () = run_test_tt_main suite

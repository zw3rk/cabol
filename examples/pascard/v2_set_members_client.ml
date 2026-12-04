(* External installed-library client for public additive [Set_members]. *)

module S = Cabol_pascard.Surface_ast

let pos ~line ~column = { S.offset = 0; line; column }

let span =
  {
    S.filename = "examples/pascard/v2_set_members_client.ml";
    start_pos = pos ~line:1 ~column:1;
    end_pos = pos ~line:1 ~column:8;
  }

let () =
  let member = S.Identifier { S.spelling = "ben"; span } in
  let init = S.Set_members [ member ] in
  match init with
  | S.Set_members [ S.Identifier { spelling; _ } ]
    when String.equal spelling "ben" ->
      print_endline "v2_const_init.Set_members ok"
  | S.Scalar_value _ ->
      prerr_endline "Set_members must not be Scalar_value";
      exit 1
  | _ ->
      prerr_endline "Set_members pattern match failed";
      exit 1

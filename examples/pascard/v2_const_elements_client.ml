(* External installed-library client for pre-lane [v2_const_decl.elements].
   Built against [cabol.pascard] after [dune build @install]. *)

module S = Cabol_pascard.Surface_ast

let pos ~line ~column = { S.offset = 0; line; column }

let span =
  {
    S.filename = "examples/pascard/v2_const_elements_client.ml";
    start_pos = pos ~line:1 ~column:1;
    end_pos = pos ~line:1 ~column:8;
  }

let () =
  let member = S.Identifier { S.spelling = "ben"; span } in
  let decl : S.v2_const_decl =
    {
      name = { S.spelling = "authorized"; span };
      typ = S.Named { S.spelling = "Authorized"; span };
      elements = [ member ];
      span;
    }
  in
  match decl with
  | { elements = [ S.Identifier { spelling; _ } ]; _ }
    when String.equal spelling "ben" ->
      print_endline "v2_const_decl.elements ok"
  | _ ->
      prerr_endline "v2_const_decl.elements pattern match failed";
      exit 1

(* Negative installed-tree client (lane 88 r26). Even with the installed
   [.private] directory on [-I], the retired Menhir chain must not compile
   or link: [Parse_checked]/[Parser]/[Lexer] left the installed library
   with the retired host-IR surface. *)

let () =
  ignore Cabol_pascard__Parse_checked.menhir_of_string;
  ignore Cabol_pascard__Lexer.v2_token;
  ignore Cabol_pascard__Parser.EOF;
  print_endline "private-menhir-ok"

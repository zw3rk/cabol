open Lamada_ast

let read_forms ~path source = Lamada_lex.read_all ~path source

let parse_source ~path source =
  let forms = read_forms ~path source in
  match program_of_sx path forms with
  | Ok p -> p
  | Error (code, sp, msg) -> raise (Refuse (code, sp, msg, None, []))

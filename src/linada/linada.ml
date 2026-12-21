(** LinAda facade: parse/check/lower entry points over the pure
    [cabol.linada] library (browser-safe: no [unix]/[yojson]). *)
module Ast = Linada_ast
module Lex = Linada_lex
module Parse = Linada_parse
module Pp = Linada_pp
module Check = Linada_check
module Lower = Linada_lower

let language_id = "linada"
let language_version = "0.1.0"

let diag_of_refuse (code, sp, msg, help, related) =
  Cabol_backend.Diagnostic.error ~code ~message:msg ~primary:sp ?help ~related
    ~origin:(Ast.origin_of_code code) ~language_id ()

let parse_source ~path source =
  try Ok (Parse.parse_source ~path source)
  with Ast.Refuse (code, sp, msg, help, related) -> Error [ diag_of_refuse (code, sp, msg, help, related) ]

let check_source ~path source =
  try
    let p = Parse.parse_source ~path source in
    ([], Some (Check.check_program p))
  with Ast.Refuse (code, sp, msg, help, related) ->
    ([ diag_of_refuse (code, sp, msg, help, related) ], None)

let program_of_source ~path source =
  match check_source ~path source with
  | (ds, None) -> Error ds
  | (_ds, Some ck) -> (
      try Lower.program_of_checked ck
      with Ast.Refuse (code, sp, msg, help, related) -> Error [ diag_of_refuse (code, sp, msg, help, related) ])

let compile_source = Lower.compile_source

let check_diags ~path source =
  let (ds, _) = check_source ~path source in
  ds

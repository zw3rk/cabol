module Ast = Adatalk_ast
module Lex = Adatalk_lex
module Parse = Adatalk_parse
module Pp = Adatalk_pp
module Check = Adatalk_check
module Lower = Adatalk_lower

let language_id = "adatalk"
let language_version = "0.1.0"

let diag_of_refuse (code, sp, msg, help, related) =
  Cabol_backend.Diagnostic.error ~code ~message:msg ~primary:sp ?help ~related
    ~origin:Cabol_backend.Diagnostic.Parser ~language_id ()

let parse_source ~path source =
  try Ok (Parse.parse_source ~path source)
  with Ast.Refuse (code, sp, msg, help, related) -> Error [ diag_of_refuse (code, sp, msg, help, related) ]

let check_source ~path source = Check.check_source ~path source

let program_of_source ~path source =
  match check_source ~path source with
  | (ds, None) -> Error ds
  | (ds, Some ck) ->
      if Cabol_backend.Diagnostic.has_error ds then Error ds
      else Lower.program_of_checked ck

let compile_source = Lower.compile_source

let check_diags ~path source =
  let (ds, _) = check_source ~path source in
  ds
